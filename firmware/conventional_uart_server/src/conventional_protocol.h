#ifndef CONVENTIONAL_PROTOCOL_H
#define CONVENTIONAL_PROTOCOL_H

#include <stdint.h>

#define CFP_MAGIC_0             ((uint8_t)'C')
#define CFP_MAGIC_1             ((uint8_t)'F')
#define CFP_MAGIC_2             ((uint8_t)'4')
#define CFP_MAGIC_3             ((uint8_t)'X')
#define CFP_VERSION             1U
#define CFP_REQUEST_MATMUL      0x01U
#define CFP_RESPONSE_MATMUL     0x81U
#define CFP_HEADER_BYTES        12U
#define CFP_CRC_BYTES           2U
#define CFP_INPUT_PAYLOAD_BYTES 128U
#define CFP_RESULT_PAYLOAD_BYTES 256U
#define CFP_MAX_PAYLOAD_BYTES   CFP_RESULT_PAYLOAD_BYTES
#define CFP_REQUEST_FRAME_BYTES (CFP_HEADER_BYTES + CFP_INPUT_PAYLOAD_BYTES + CFP_CRC_BYTES)
#define CFP_RESULT_FRAME_BYTES  (CFP_HEADER_BYTES + CFP_RESULT_PAYLOAD_BYTES + CFP_CRC_BYTES)
#define CFP_ERROR_FRAME_BYTES   (CFP_HEADER_BYTES + CFP_CRC_BYTES)

enum cfp_status {
    CFP_STATUS_OK = 0U,
    CFP_STATUS_BAD_VERSION = 1U,
    CFP_STATUS_BAD_TYPE = 2U,
    CFP_STATUS_BAD_LENGTH = 3U,
    CFP_STATUS_BAD_CRC = 4U,
    CFP_STATUS_BAD_FLAGS = 5U,
    CFP_STATUS_ACCEL_TIMEOUT = 6U,
    CFP_STATUS_ACCEL_STATE = 7U
};

uint16_t cfp_crc16_ccitt_false(const uint8_t *data, uint32_t length);
uint16_t cfp_load_le16(const uint8_t *data);
uint32_t cfp_load_le32(const uint8_t *data);
void cfp_store_le16(uint8_t *data, uint16_t value);
void cfp_store_le32(uint8_t *data, uint32_t value);
void cfp_make_header(uint8_t *frame, uint8_t message_type, uint16_t sequence,
                     uint16_t payload_length, uint8_t status);
void cfp_finish_frame(uint8_t *frame, uint16_t payload_length);

#endif
