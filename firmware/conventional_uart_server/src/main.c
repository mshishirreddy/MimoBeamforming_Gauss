#include <stdint.h>
#include <string.h>

#include "conventional_protocol.h"
#include "xil_io.h"
#include "xparameters.h"
#include "xtime_l.h"
#include "xuartps.h"

#define ACCEL_BASE          XPAR_GAUSS_ACCELERATOR_AX_0_S00_AXI_BASEADDR
#define REG_CONTROL         0x00U
#define REG_DATA            0x04U
#define REG_INDEX           0x08U
#define REG_STATUS          0x0CU
#define STATUS_BUSY         0x01U
#define STATUS_DONE         0x02U
#define STATUS_MASK         0x03U
#define UART_BAUD_RATE      115200U
#define RX_IDLE_TIMEOUT_MS  1000U
#define FRAME_TIMEOUT_MS    2000U
#define TX_TIMEOUT_MS      2000U
#define ACCEL_TIMEOUT_MS    1000U
#define RX_MAX_BYTES        (CFP_HEADER_BYTES + CFP_MAX_PAYLOAD_BYTES + CFP_CRC_BYTES)

typedef struct {
    uint16_t sequence;
    uint16_t payload_length;
    uint8_t payload[CFP_INPUT_PAYLOAD_BYTES];
    uint8_t status;
} request_t;

static XUartPs Uart;

static XTime milliseconds_to_ticks(uint32_t milliseconds)
{
    return (((XTime)COUNTS_PER_SECOND) * (XTime)milliseconds) / (XTime)1000U;
}

static XTime deadline_after_ms(uint32_t milliseconds)
{
    XTime now;
    XTime_GetTime(&now);
    return now + milliseconds_to_ticks(milliseconds);
}

static int deadline_expired(XTime deadline)
{
    XTime now;
    XTime_GetTime(&now);
    return now >= deadline;
}

static int uart_initialize(void)
{
    XUartPs_Config *config;
    XUartPsFormat format;

    config = XUartPs_LookupConfig(XPAR_XUARTPS_0_DEVICE_ID);
    if (config == NULL) {
        return -1;
    }
    if (XUartPs_CfgInitialize(&Uart, config, config->BaseAddress) != XST_SUCCESS) {
        return -1;
    }

    format.BaudRate = UART_BAUD_RATE;
    format.DataBits = XUARTPS_FORMAT_8_BITS;
    format.Parity = XUARTPS_FORMAT_NO_PARITY;
    format.StopBits = XUARTPS_FORMAT_1_STOP_BIT;
    if (XUartPs_SetDataFormat(&Uart, &format) != XST_SUCCESS) {
        return -1;
    }
    /* The ZedBoard USB-UART bridge carries TX/RX only; disable modem flow control. */
    XUartPs_SetOptions(&Uart, 0U);
    return 0;
}

static int uart_read_byte_until(uint8_t *byte, XTime deadline)
{
    while (!deadline_expired(deadline)) {
        if (XUartPs_Recv(&Uart, byte, 1U) == 1U) {
            return 1;
        }
    }
    return 0;
}

static int uart_read_exact_until(uint8_t *buffer, uint32_t length, XTime deadline)
{
    uint32_t received = 0U;

    while (received < length && !deadline_expired(deadline)) {
        uint32_t count = XUartPs_Recv(&Uart, &buffer[received], length - received);
        received += count;
    }
    return received == length ? 0 : -1;
}

static int uart_write_all(const uint8_t *buffer, uint32_t length)
{
    uint32_t sent = 0U;
    XTime deadline = deadline_after_ms(TX_TIMEOUT_MS);

    while (sent < length && !deadline_expired(deadline)) {
        uint32_t count = XUartPs_Send(&Uart, (uint8_t *)&buffer[sent], length - sent);
        sent += count;
    }
    if (sent != length) {
        return -1;
    }
    while (XUartPs_IsTransmitEmpty(&Uart) == 0U && !deadline_expired(deadline)) {
        /* Polling is bounded so a failed UART cannot wedge the command loop. */
    }
    return XUartPs_IsTransmitEmpty(&Uart) != 0U ? 0 : -1;
}

/* Return 1 for a valid request, 0 for idle/partial input, and -1 for a frame
 * that has enough header information to return a protocol error. */
static int receive_request(request_t *request)
{
    uint8_t sync[4] = {0U, 0U, 0U, 0U};
    uint8_t byte;
    uint8_t frame[RX_MAX_BYTES];
    uint32_t used = 0U;
    uint16_t length;
    uint16_t received_crc;
    uint16_t calculated_crc;
    XTime deadline;

    deadline = deadline_after_ms(RX_IDLE_TIMEOUT_MS);
    for (;;) {
        if (!uart_read_byte_until(&byte, deadline)) {
            return 0;
        }
        if (used < 4U) {
            sync[used++] = byte;
        } else {
            sync[0] = sync[1];
            sync[1] = sync[2];
            sync[2] = sync[3];
            sync[3] = byte;
        }
        if (used == 4U && sync[0] == CFP_MAGIC_0 && sync[1] == CFP_MAGIC_1 &&
            sync[2] == CFP_MAGIC_2 && sync[3] == CFP_MAGIC_3) {
            break;
        }
    }

    memcpy(frame, sync, 4U);
    deadline = deadline_after_ms(FRAME_TIMEOUT_MS);
    if (uart_read_exact_until(&frame[4], CFP_HEADER_BYTES - 4U, deadline) != 0) {
        return 0;
    }

    request->sequence = cfp_load_le16(&frame[6]);
    request->payload_length = cfp_load_le16(&frame[8]);
    request->status = CFP_STATUS_OK;
    length = request->payload_length;
    if (length > CFP_MAX_PAYLOAD_BYTES) {
        request->status = CFP_STATUS_BAD_LENGTH;
        return -1;
    }
    if (uart_read_exact_until(&frame[CFP_HEADER_BYTES],
                              (uint32_t)length + CFP_CRC_BYTES, deadline) != 0) {
        request->status = CFP_STATUS_BAD_LENGTH;
        return -1;
    }

    received_crc = cfp_load_le16(&frame[CFP_HEADER_BYTES + length]);
    calculated_crc = cfp_crc16_ccitt_false(frame, CFP_HEADER_BYTES + length);
    if (received_crc != calculated_crc) {
        request->status = CFP_STATUS_BAD_CRC;
        return -1;
    }
    if (frame[4] != CFP_VERSION) {
        request->status = CFP_STATUS_BAD_VERSION;
        return -1;
    }
    if (frame[5] != CFP_REQUEST_MATMUL) {
        request->status = CFP_STATUS_BAD_TYPE;
        return -1;
    }
    if (length != CFP_INPUT_PAYLOAD_BYTES) {
        request->status = CFP_STATUS_BAD_LENGTH;
        return -1;
    }
    if (frame[10] != CFP_STATUS_OK || frame[11] != 0U) {
        request->status = CFP_STATUS_BAD_FLAGS;
        return -1;
    }

    memcpy(request->payload, &frame[CFP_HEADER_BYTES], CFP_INPUT_PAYLOAD_BYTES);
    return 1;
}

static void send_response(uint16_t sequence, uint8_t status, const uint8_t *payload,
                          uint16_t payload_length)
{
    uint8_t frame[CFP_RESULT_FRAME_BYTES];
    uint32_t frame_length;

    if (status != CFP_STATUS_OK) {
        payload_length = 0U;
    }
    cfp_make_header(frame, CFP_RESPONSE_MATMUL, sequence, payload_length, status);
    if (payload_length != 0U && payload != NULL) {
        memcpy(&frame[CFP_HEADER_BYTES], payload, payload_length);
    }
    cfp_finish_frame(frame, payload_length);
    frame_length = CFP_HEADER_BYTES + (uint32_t)payload_length + CFP_CRC_BYTES;
    (void)uart_write_all(frame, frame_length);
}

static uint8_t run_accelerator(const request_t *request, uint8_t *result_payload)
{
    uint32_t index;
    uint32_t status;
    XTime deadline;

    for (index = 0U; index < 32U; ++index) {
        Xil_Out32((UINTPTR)(ACCEL_BASE + REG_INDEX), index);
        Xil_Out32((UINTPTR)(ACCEL_BASE + REG_DATA),
                  cfp_load_le32(&request->payload[index * 4U]));
    }

    Xil_Out32((UINTPTR)(ACCEL_BASE + REG_CONTROL), 1U);
    deadline = deadline_after_ms(ACCEL_TIMEOUT_MS);
    for (;;) {
        status = Xil_In32((UINTPTR)(ACCEL_BASE + REG_STATUS));
        if ((status & ~STATUS_MASK) != 0U ||
            (status & STATUS_MASK) == STATUS_MASK) {
            return CFP_STATUS_ACCEL_STATE;
        }
        if ((status & STATUS_DONE) != 0U) {
            break;
        }
        if (deadline_expired(deadline)) {
            return CFP_STATUS_ACCEL_TIMEOUT;
        }
    }

    for (index = 0U; index < 64U; ++index) {
        uint32_t word;
        Xil_Out32((UINTPTR)(ACCEL_BASE + REG_INDEX), 32U + index);
        word = Xil_In32((UINTPTR)(ACCEL_BASE + REG_DATA));
        cfp_store_le32(&result_payload[index * 4U], word);
    }
    return CFP_STATUS_OK;
}

int main(void)
{
    request_t request;
    uint8_t result_payload[CFP_RESULT_PAYLOAD_BYTES];

    if (uart_initialize() != 0) {
        for (;;) { }
    }

    for (;;) {
        int result = receive_request(&request);
        if (result == 0) {
            continue;
        }
        if (result < 0) {
            send_response(request.sequence, request.status, NULL, 0U);
            continue;
        }

        request.status = run_accelerator(&request, result_payload);
        send_response(request.sequence, request.status,
                      request.status == CFP_STATUS_OK ? result_payload : NULL,
                      request.status == CFP_STATUS_OK ? CFP_RESULT_PAYLOAD_BYTES : 0U);
    }
}
