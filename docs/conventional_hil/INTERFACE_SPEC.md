# Conventional 4×4 accelerator interface specification

Status: AXI-Lite and reset behavior are verified from the exported hardware platform and RTL. CFP1 firmware and the MATLAB packet client are now built. COM8 and physical FPGA behavior remain unverified because this preparation intentionally stops before serial access or programming.

## Hardware and clock

- Design: `gauss_accelerator_bd_wrapper`, conventional 4×4 complex systolic implementation.
- Device: `xc7z020clg484-1`.
- Accelerator AXI-Lite base: `0x43C00000`, mapped range 64 KiB.
- Accelerator register bus: 32-bit AXI4-Lite.
- FPGA clock: `clk_fpga_0`, 10.000 ns period (100 MHz).
- PS UART1 is enabled on MIO 48–49, with its 50 MHz UART input clock. The ZedBoard connector table maps TX to MIO48 and RX to MIO49. The standalone firmware configures 115200 baud, 8 data bits, no parity, one stop bit, and no flow control.
- The [ZedBoard Hardware User Guide v2.2](https://files.digilent.com/resources/programmable-logic/zedboard/ZedBoard_HW_UG_v2_2.pdf) identifies J14 as the board's USB-to-UART connection via the CY7C64225 bridge. The user reports that this bridge appears as COM8 on their PC; this session deliberately did not enumerate or open COM8, so that port identity was not independently checked.
- XSA: `hardware/conventional_timing_fixed_20261029.xsa`, exported from the current routed timing-fixed checkpoint with the matching bitstream included. The extracted bitstream is `bitstream/conventional_timing_fixed_20261029.bit`.

## AXI-Lite register map

All offsets below are byte offsets from `0x43C00000`. Software should perform one register transaction at a time and wait for the AXI response before issuing the next transaction.

| Offset | Name | Access | Meaning |
| --- | --- | --- | --- |
| `0x00` | CONTROL | write / read | Write bit 0 with byte strobe 0 set to start while idle. Read bits `[1:0]` as `{done,busy}`. |
| `0x04` | DATA | write / read | Write input word at the current INDEX for indexes 0–31. Read matrix words at 0–31 or result words at 32–95. |
| `0x08` | INDEX | write / read | Selects the DATA word. Index 0–15 is A, 16–31 is B, and 32–95 reads output words. |
| `0x0C` | STATUS | read-only | Bits `[1:0]` are `{done,busy}`, identical to CONTROL readback. |

The RTL captures AXI write address and data independently and commits the write when both are present. There is no accelerator error bit. Writing CONTROL bit 0 while busy does not start another transaction. An accepted start asserts `busy` and clears `done`; completion clears `busy` and sets `done`. A later accepted start clears `done`. The array is reset internally for two controller cycles per accepted operation.

The block design feeds `processing_system7_0/FCLK_RESET0_N` into the `proc_sys_reset` external reset input. Its synchronized active-low `peripheral_aresetn` drives the AXI interconnect and accelerator `s00_axi_aresetn`. When reset is asserted, the AXI register state, input words, output words, `busy`, and `done` clear; the controller returns to `ST_IDLE` and holds the systolic array in reset. Firmware therefore expects the platform/PS reset sequence to have completed before serving requests. A watchdog timeout is reported to the host if the accelerator does not assert `done` within one second.

## Matrix and arithmetic format

- Dimensions: two 4×4 complex matrices, `A` and `B`; compute `C = A × B`.
- Input component: signed 16-bit Q4.12 raw integer. The real and imaginary components are not converted to floating point on the AXI bus.
- Matrix order: row-major, with A followed by B. For each complex value, the 32-bit word is `{imag[15:0], real[15:0]}`; real is the low halfword and imaginary is the high halfword. Both halves are signed two's-complement values.
- Input indexes: `A[row*4+col]` at 0–15, then `B[row*4+col]` at 16–31.
- Each PE uses four signed 16×16 products. The RTL forms `real_raw = ac - bd` and `imag_raw = ad + bc` at 33-bit signed width, applies arithmetic `>>> 12`, sign-extends the scaled term, and accumulates it in a signed 40-bit register.
- Truncation is arithmetic floor for negative values, as produced by a signed arithmetic right shift. Accumulator addition is 40-bit two's-complement addition. With four terms and signed 16-bit inputs, each output component is bounded by `4 × 2^19 = 2^21`, so 40-bit wraparound is not reachable for a valid 4×4 product.
- Output registers are row-major by PE. Each PE occupies four DATA indexes: real low 32 bits, real high 8 bits in a 32-bit sign-extended word, imaginary low 32 bits, then imaginary high 8 bits sign-extended to 32 bits. PE index is `row*4+col`; its first DATA index is `32 + 4*PE`.

## Feed and completion timing

- The controller accepts four matrix-product terms, `k=0..3`, on four consecutive feed cycles.
- Operand and valid forwarding across each systolic hop is one cycle. The PE registers each scaled product term and applies its delayed valid bit to the accumulator on the next edge. Thus each valid product term contributes exactly once; the per-PE product-to-accumulator latency is two edges, while the initiation interval is one term per cycle.
- The controller provides two array reset cycles, four feed cycles, and eight drain cycles before latching the stable 16-PE outputs. The eight-cycle drain covers the six-hop farthest-PE skew plus product capture and accumulation. Completion is asserted after the result-store state; allow AXI read/write overhead and use a finite software timeout.
- This schedule is validated by the conventional array and AXI integration self-checking simulations. The nominal controller latency is about 15 accelerator clocks after the accepted start edge; software should poll STATUS with a bounded timeout instead of assuming an exact bus-visible cycle count.

## UART packet and firmware

The complete versioned packet format is in [conventional protocol header](../../firmware/conventional_uart_server/src/conventional_protocol.h) and [implementation](../../firmware/conventional_uart_server/src/conventional_protocol.c). Briefly, CFP1 uses the `CF4X` magic, a 12-byte header, little-endian fields and payload values, and CRC-16/CCITT-FALSE. A request is 142 bytes carrying two row-major 4×4 complex matrices. A successful response is 270 bytes containing 64 little-endian AXI result words; an error response is 14 bytes with a status and no payload. The request carries signed 16-bit raw Q4.12 components without host floating-point conversion.

Firmware sources are in `firmware/conventional_uart_server/src/`; the standalone Cortex-A9 application is built from the exported XSA platform. Build commands and artifact paths are in [build notes](BUILD.md). The built ELF is `a locally built Vitis Debug application`.

The offline MATLAB path is `conventional_hil_test('offline')`. It performs codec/CRC, independent fixed-point, mocked partial-byte transport, timeout, and reporting checks without constructing a serial object. The physical path is explicitly invoked with `conventional_hil_test('hil',struct('Port','COM8'))`; it opens only the named port and does not program the FPGA. That HIL call was not made in this task. No physical UART access or hardware validation is claimed.


