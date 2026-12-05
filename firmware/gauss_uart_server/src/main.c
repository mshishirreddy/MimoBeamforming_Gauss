#include "xil_io.h"
#include "xil_types.h"
#include "xparameters.h"
#include "xstatus.h"
#include "xuartps.h"
#include "xtime_l.h"

#define ACCEL_BASE XPAR_GAUSS_ACCELERATOR_AX_0_S00_AXI_BASEADDR
#define REG_CONTROL 0x0U
#define REG_DATA 0x4U
#define REG_INDEX 0x8U
#define REG_STATUS 0xCU
#define STATUS_DONE 0x2U
#define STATUS_BUSY 0x1U
#define WAIT_LIMIT 10000000U
#define UART_DEVICE_ID XPAR_XUARTPS_0_DEVICE_ID
#define UART_BAUDRATE 115200U
#define UART_TIMEOUT_SEC 2U
#define MATRIX_BYTES 128U
#define RESULT_WORDS 64U
#define RESULT_BYTES (RESULT_WORDS * 4U)
#define RESPONSE_BYTES (4U + 1U + RESULT_BYTES + 2U)
#define STATUS_OK 0U
#define STATUS_BAD_CRC 1U
#define STATUS_ACCEL_TIMEOUT 2U

static XUartPs Uart;
static const u8 REQ_MAGIC[4] = {'G','M','4','X'};
static const u8 RESP_MAGIC[4] = {'G','R','4','X'};

static u16 crc16(const u8 *p, u32 n) {
    u16 crc = 0xFFFFU;
    u32 i; int b;
    for (i=0; i<n; ++i) {
        crc ^= (u16)p[i] << 8 ;
        for (b=0; b<8; ++b)
            crc = (crc & 0x8000U) ? (u16)((crc << 1) ^ 0x1021U) : (u16)(crc << 1);
    }
    return crc;
}
static u16 get16(const u8 *p) { return (u16)((u16)p[0] | ((u16)p[1]<<8)); }
static void put16(u8 *p, u16 v) { p[0]=(u8)v; p[1]=(u8)(v>>8); }
static void put32(u8 *p, u32 v) {
    p[0]=(u8)v; p[1]=(u8)(v>>8); p[2]=(u8)(v>>16); p[3]=(u8)(v>>24);
}
static int rxbyte(u8 *b) {
    XTime start, now;
    XTime_GetTime(&start);
    do {
        if (XUartPs_Recv(&Uart, b, 1U) == 1U) return XST_SUCCESS;
        XTime_GetTime(&now);
    } while ((now-start) < ((XTime)UART_TIMEOUT_SEC*(XTime)COUNTS_PER_SECOND));
    return XST_FAILURE;
}
static int rxexact(u8 *p, u32 n) {
    u32 i;
    for (i=0; i<n; ++i) if (rxbyte(&p[i]) != XST_SUCCESS) return XST_FAILURE;
    return XST_SUCCESS;
}
static int txall(const u8 *p, u32 n) {
    u32 sent=0, count; XTime start, now;
    XTime_GetTime(&start);
    while (sent<n) {
        count=XUartPs_Send(&Uart, (u8 *)&p[sent], n-sent);
        sent+=count;
        if (sent<n) {
            XTime_GetTime(&now);
            if ((now-start) >= ((XTime)UART_TIMEOUT_SEC*(XTime)COUNTS_PER_SECOND)) return XST_FAILURE;
        }
    }
    XTime_GetTime(&start);
    while (XUartPs_IsSending(&Uart)) {
        XTime_GetTime(&now);
        if ((now-start) >= ((XTime)UART_TIMEOUT_SEC*(XTime)COUNTS_PER_SECOND)) return XST_FAILURE;
    }
    return XST_SUCCESS;
}
static void find_header(void) {
    u8 w[4]={0,0,0,0}, b; u32 filled=0, i;
    for (;;) {
        if (rxbyte(&b)!=XST_SUCCESS) continue;
        if (filled<4U) w[filled++]=b;
        else { w[0]=w[1]; w[1]=w[2]; w[2]=w[3]; w[3]=b; }
        if (filled==4U) {
            for (i=0; i<4U && w[i]==REQ_MAGIC[i]; ++i) {}
            if (i==4U) return;
        }
    }
}
static void writeword(u32 index, u32 value) {
    Xil_Out32(ACCEL_BASE+REG_INDEX,index);
    Xil_Out32(ACCEL_BASE+REG_DATA,value);
}
static u32 readword(u32 index) {
    Xil_Out32(ACCEL_BASE+REG_INDEX,index);
    return Xil_In32(ACCEL_BASE+REG_DATA);
}
static u32 packq12(s16 r, s16 im) {
    return (((u32)(u16)im)<<16) | (u32)(u16)r;
}
static void response(u8 status, const u8 *result) {
    u8 frame[RESPONSE_BYTES]; u32 i;
    u16 crc;
    for (i=0;i<4U;++i) frame[i]=RESP_MAGIC[i];
    frame[4]=status;
    for (i=0;i<RESULT_BYTES;++i) frame[5U+i]=(result!=0) ? result[i] : 0U;
    crc=crc16(&frame[4],1U+RESULT_BYTES);
    put16(&frame[5U+RESULT_BYTES],crc);
    (void)txall(frame,RESPONSE_BYTES);
}
static u8 execute(const u8 *payload, u8 *result) {
    u32 i, t, status, base;
    for (i=0;i<32U;++i) {
        base=i*4U;
        writeword(i,packq12((s16)get16(&payload[base]),(s16)get16(&payload[base+2U])));
    }
    Xil_Out32(ACCEL_BASE+REG_CONTROL,1U);
    status=0U;
    for (t=0;t<WAIT_LIMIT;++t) {
        status=Xil_In32(ACCEL_BASE+REG_STATUS);
        if ((status&STATUS_DONE)!=0U) break;
        (void)(status&STATUS_BUSY);
    }
    if ((status&STATUS_DONE)==0U) return STATUS_ACCEL_TIMEOUT;
    for (i=0;i<16U;++i) {
        base=32U+i*4U;
        put32(&result[(i*4U+0U)*4U],readword(base));
        put32(&result[(i*4U+1U)*4U],readword(base+1U));
        put32(&result[(i*4U+2U)*4U],readword(base+2U));
        put32(&result[(i*4U+3U)*4U],readword(base+3U));
    }
    return STATUS_OK;
}
int main(void) {
    XUartPs_Config *cfg;
    u8 payload[MATRIX_BYTES], result[RESULT_BYTES], crcbytes[2], status;
    u16 got, want;
    cfg=XUartPs_LookupConfig(UART_DEVICE_ID);
    if (cfg==0) return XST_FAILURE;
    if (XUartPs_CfgInitialize(&Uart,cfg,cfg->BaseAddress)!=XST_SUCCESS) return XST_FAILURE;
    if (XUartPs_SetBaudRate(&Uart,UART_BAUDRATE)!=XST_SUCCESS) return XST_FAILURE;
    (void)XUartPs_SetOptions(&Uart,0U);
    /* UART is binary-only; do not use xil_printf() while this server runs. */
    for (;;) {
        find_header();
        if (rxexact(payload,MATRIX_BYTES)!=XST_SUCCESS || rxexact(crcbytes,2U)!=XST_SUCCESS) continue;
        got=get16(crcbytes); want=crc16(payload,MATRIX_BYTES);
        if (got!=want) { response(STATUS_BAD_CRC,0); continue; }
        status=execute(payload,result);
        response(status,(status==STATUS_OK)?result:0);
    }
}
