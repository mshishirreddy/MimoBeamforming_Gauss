#include "xil_io.h"
#include "xil_printf.h"
#include "xparameters.h"
#include "xstatus.h"

#define ACCEL_BASE XPAR_GAUSS_ACCELERATOR_AX_0_S00_AXI_BASEADDR
#define REG_CONTROL 0x0U
#define REG_DATA    0x4U
#define REG_INDEX   0x8U
#define REG_STATUS  0xCU
#define STATUS_DONE 0x2U
#define STATUS_BUSY 0x1U
#define WAIT_LIMIT  10000000U

static long long reconstruct_signed_40(u32 low_word, u32 high_word)
{
    unsigned long long raw =
        (((unsigned long long)(high_word & 0xFFU)) << 32) | low_word;
    const unsigned long long sign_bit = 1ULL << 39;
    const unsigned long long low_39_mask = sign_bit - 1ULL;

    if ((raw & sign_bit) != 0ULL) {
        return (long long)(raw & low_39_mask) - (long long)sign_bit;
    }
    return (long long)raw;
}

static void write_indexed_word(u32 index, u32 value)
{
    Xil_Out32(ACCEL_BASE + REG_INDEX, index);
    Xil_Out32(ACCEL_BASE + REG_DATA, value);
}

static u32 read_indexed_word(u32 index)
{
    Xil_Out32(ACCEL_BASE + REG_INDEX, index);
    return Xil_In32(ACCEL_BASE + REG_DATA);
}

static u32 pack_complex_q12(s32 real, s32 imag)
{
    return (((u32)imag & 0xFFFFU) << 16) | ((u32)real & 0xFFFFU);
}

int main(void)
{
    int i, j;
    u32 timeout;
    u32 status;
    u32 result_index;
    u32 got_real_low, got_real_high, got_imag_low, got_imag_high;
    s32 expected_real, expected_imag;
    u32 expected_real_low, expected_real_high;
    u32 expected_imag_low, expected_imag_high;
    long long reconstructed_real, reconstructed_imag;
    int busy_seen = 0;
    int errors = 0;

    xil_printf("Gauss 4x4 accelerator AXI test at 0x%08lx\r\n",
               (unsigned long)ACCEL_BASE);

    /* A(i,k)=(k+1)+j(i+1), Q4.12, row-major words 0..15. */
    for (i = 0; i < 4; ++i) {
        for (j = 0; j < 4; ++j) {
            write_indexed_word((u32)(i * 4 + j),
                pack_complex_q12((j + 1) * 4096, (i + 1) * 4096));
        }
    }

    /* B(k,j)=(j+1)+j(k+1), Q4.12, row-major words 16..31. */
    for (i = 0; i < 4; ++i) {
        for (j = 0; j < 4; ++j) {
            write_indexed_word((u32)(16 + i * 4 + j),
                pack_complex_q12((j + 1) * 4096, (i + 1) * 4096));
        }
    }

    Xil_Out32(ACCEL_BASE + REG_CONTROL, 1U);
    for (timeout = 0; timeout < WAIT_LIMIT; ++timeout) {
        status = Xil_In32(ACCEL_BASE + REG_STATUS);
        if ((status & STATUS_BUSY) != 0U) {
            busy_seen = 1;
        }
        if ((status & STATUS_DONE) != 0U) {
            break;
        }
    }
    if ((status & STATUS_DONE) == 0U) {
        xil_printf("FAIL: completion timeout, status=0x%08lx\r\n",
                   (unsigned long)status);
        return XST_FAILURE;
    }
    if (busy_seen == 0) {
        xil_printf("FAIL: busy was never observed after start, status=0x%08lx\r\n",
                   (unsigned long)status);
        return XST_FAILURE;
    }
    if ((status & STATUS_BUSY) != 0U) {
        xil_printf("FAIL: done and busy asserted together, status=0x%08lx\r\n",
                   (unsigned long)status);
        return XST_FAILURE;
    }

    for (i = 0; i < 4; ++i) {
        for (j = 0; j < 4; ++j) {
            result_index = 32U + (u32)(i * 4 + j) * 4U;
            expected_real = (j - i) * 10 * 4096;
            expected_imag = (30 + 4 * (i + 1) * (j + 1)) * 4096;
            expected_real_low = (u32)expected_real;
            expected_real_high = (expected_real < 0) ? 0xFFFFFFFFU : 0U;
            expected_imag_low = (u32)expected_imag;
            expected_imag_high = (expected_imag < 0) ? 0xFFFFFFFFU : 0U;

            got_real_low = read_indexed_word(result_index);
            got_real_high = read_indexed_word(result_index + 1U);
            got_imag_low = read_indexed_word(result_index + 2U);
            got_imag_high = read_indexed_word(result_index + 3U);

            reconstructed_real = reconstruct_signed_40(got_real_low, got_real_high);
            reconstructed_imag = reconstruct_signed_40(got_imag_low, got_imag_high);

            if ((got_real_low != expected_real_low) ||
                (got_real_high != expected_real_high) ||
                (got_imag_low != expected_imag_low) ||
                (got_imag_high != expected_imag_high) ||
                (reconstructed_real != (long long)expected_real) ||
                (reconstructed_imag != (long long)expected_imag)) {
                xil_printf("FAIL PE[%d,%d] R=%08lx:%08lx I=%08lx:%08lx expected R=%08lx:%08lx I=%08lx:%08lx\r\n",
                    i, j,
                    (unsigned long)got_real_high,
                    (unsigned long)got_real_low,
                    (unsigned long)got_imag_high,
                    (unsigned long)got_imag_low,
                    (unsigned long)expected_real_high,
                    (unsigned long)expected_real_low,
                    (unsigned long)expected_imag_high,
                    (unsigned long)expected_imag_low);
                ++errors;
            } else {
                xil_printf("PASS PE[%d,%d] real=%ld imag=%ld\r\n",
                    i, j, (long)expected_real, (long)expected_imag);
            }
        }
    }

    if (errors != 0) {
        xil_printf("FAIL: %d result checks failed\r\n", errors);
        return XST_FAILURE;
    }

    xil_printf("PASS: all 16 PEs and 64 result words verified\r\n");
    return XST_SUCCESS;
}
