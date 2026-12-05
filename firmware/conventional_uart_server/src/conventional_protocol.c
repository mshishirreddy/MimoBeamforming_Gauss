#include "conventional_protocol.h"

uint16_t cfp_crc16_ccitt_false(const uint8_t *data, uint32_t length)
{
    uint16_t crc = 0xFFFFU;
    uint32_t i;
    uint8_t bit;

    for (i = 0U; i < length; ++i) {
        crc ^= (uint16_t)((uint16_t)data[i] << 8);
        for (bit = 0U; bit < 8U; ++bit) {
            if ((crc & 0x8000U) != 0U) {
                crc = (uint16_t)((crc << 1) ^ 0x1021U);
            } else {
                crc = (uint16_t)(crc << 1);
            }
        }
    }
    return crc;
}

uint16_t cfp_load_le16(const uint8_t *data)
{
    return (uint16_t)((uint16_t)data[0] | ((uint16_t)data[1] << 8));
}

uint32_t cfp_load_le32(const uint8_t *data)
{
    return ((uint32_t)data[0]) |
           ((uint32_t)data[1] << 8) |
           ((uint32_t)data[2] << 16) |
           ((uint32_t)data[3] << 24);
}

void cfp_store_le16(uint8_t *data, uint16_t value)
{
    data[0] = (uint8_t)(value & 0xFFU);
    data[1] = (uint8_t)(value >> 8);
}

void cfp_store_le32(uint8_t *data, uint32_t value)
{
    data[0] = (uint8_t)(value & 0xFFU);
    data[1] = (uint8_t)((value >> 8) & 0xFFU);
    data[2] = (uint8_t)((value >> 16) & 0xFFU);
    data[3] = (uint8_t)(value >> 24);
}

void cfp_make_header(uint8_t *frame, uint8_t message_type, uint16_t sequence,
                     uint16_t payload_length, uint8_t status)
{
    frame[0] = CFP_MAGIC_0;
    frame[1] = CFP_MAGIC_1;
    frame[2] = CFP_MAGIC_2;
    frame[3] = CFP_MAGIC_3;
    frame[4] = CFP_VERSION;
    frame[5] = message_type;
    cfp_store_le16(&frame[6], sequence);
    cfp_store_le16(&frame[8], payload_length);
    frame[10] = status;
    frame[11] = 0U;
}

void cfp_finish_frame(uint8_t *frame, uint16_t payload_length)
{
    uint32_t covered = CFP_HEADER_BYTES + (uint32_t)payload_length;
    uint16_t crc = cfp_crc16_ccitt_false(frame, covered);
    cfp_store_le16(&frame[covered], crc);
}
