# Conventional accelerator offline readiness report

Updated: 2026-10-29  
Project: `<repository-root>\conventional_hil`  
Scope: XSA/firmware/protocol/MATLAB offline preparation. No board programming, hardware-manager connection, COM-port enumeration, or physical serial access was performed.

## Readiness for the first physical test

The matched conventional FPGA image, current XSA, standalone UART server ELF, and CFP1 MATLAB client are ready for a first physical transaction. The recommended first case is a 4×4 identity matrix multiplied by a signed-complex matrix. MATLAB compares all 32 output components exactly against an independent fixed-point model.

No hardware result has been observed yet. The user reports that the ZedBoard USB-UART bridge is connected as COM8, but this session did not inspect Windows serial devices or open that port. The first physical run must load the exact matching image and start the ELF before the MATLAB command is run:

```matlab
results = conventional_hil_test('hil', struct('Port','COM8','TestCount',1));
```

That HIL command opens only the explicitly named port and never programs the FPGA. The harness logs the UART round-trip time; it cannot isolate FPGA compute-only time, so `FPGAComputeSeconds` remains unavailable. To capture timing-fixed FPGA and firmware together, use the XSA or its bitstream and ELF listed below. These load/run actions were intentionally not performed in this preparation.

## Current hardware platform and implementation evidence

The XSA `hardware/conventional_timing_fixed_20261029.xsa` was exported from `reports/conventional_routed_no_bit.dcp` using `tools/export_current_conventional_xsa.tcl`, with the current bitstream included. Its embedded bitstream was extracted to `bitstream/conventional_timing_fixed_20261029.bit`; the extracted file and embedded file have the same SHA-256. The bitstream differs from the existing `conventional_accelerator_timing_fixed.bit` only in the six Xilinx header date/time bytes; the configuration payload matches.

| Artifact/check | Result |
| --- | --- |
| XSA | `hardware/conventional_timing_fixed_20261029.xsa`, 470,585 bytes, SHA-256 `E6C08CE6F984218DEF6646DDA51C8BCE0B327FDFEC209A73F367D903CB10ED34` |
| Matching standalone bitstream | `bitstream/conventional_timing_fixed_20261029.bit`, 4,045,688 bytes, SHA-256 `BD7393578C243CE8080D049420C6AF98F90BF80D8BC85E15EB787CC8515DD984` |
| Standalone ARM ELF | `firmware/vitis_workspace/conventional_uart_server/Debug/conventional_uart_server.elf`, 233,688 bytes, SHA-256 `4DCCB406E39B3A5FAAC90CBA21D687CA7B1CA2D60609C5F523B55D5081B9D60F` |
| Routed checkpoint | `reports/conventional_routed_no_bit.dcp` |
| Clock target / routed WNS / WHS | 10.000 ns / +0.386 ns / +0.032 ns |
| Setup / hold failing endpoints | 0 / 0 |
| DRC / methodology | 0 DRC errors; 30 advisory messages (8 DPIP-1, 22 DPOP-2); 0 methodology violations |
| I/O analysis | Existing 130-user-I/O report reviewed; pin assignments unchanged |

The critical routed path reported for this design is `feed_k_reg[1]` to `PE00/imag_raw/PCIN[0]`, with 8.096 ns data delay (4.555 ns logic and 3.541 ns routing) and +0.386 ns slack. This is a feed/control-to-DSP cascade input path. The accumulator feedback path is no longer critical. The remaining DSP pipeline advisories do not cause timing failure. Existing reports are retained under `reports/`; no synthesis or implementation rerun was needed for the software-only protocol work because RTL and XDC were not changed. The XSA was taken from the final routed checkpoint.

## Verified address map and reset behavior

The generated platform metadata and XSA HWH confirm the accelerator base `0x43C00000`, range `0x43C00000–0x43C0FFFF`, 32-bit AXI-Lite interface, and these offsets:

| Offset | Register | Semantics |
| ---: | --- | --- |
| `0x00` | CONTROL | Write bit 0 with byte lane 0 enabled to start while idle; read bits `[1:0]` as `{done,busy}`. |
| `0x04` | DATA | Write the matrix word selected by INDEX 0–31; read input words at 0–31 or output words at 32–95. |
| `0x08` | INDEX | Select DATA word. 0–15 is A, 16–31 is B, and 32–95 selects output words. |
| `0x0C` | STATUS | Read-only `{done,busy}` in bits `[1:0]`, same as CONTROL readback. |

The AXI slave buffers AW and W independently and commits when both arrive. An accepted start asserts busy and clears done. Completion clears busy and sets done. A start write while busy is ignored; a later accepted start clears done. There is no accelerator error register. The server writes all 32 input words, starts once, polls STATUS with a one-second finite deadline, then reads 64 result words.

`processing_system7_0/FCLK_RESET0_N` feeds the `proc_sys_reset` external reset input. The synchronized active-low `peripheral_aresetn` output drives the AXI interconnect and accelerator `s00_axi_aresetn`. Reset clears the AXI handshake/register state, matrix input memory, output memory, busy/done and controller state; the controller returns to IDLE and resets the systolic array. This is the reset contract implemented by the current RTL and exported block design.

The RTL simulations previously saved in `sim_logs/array/run.log` and `sim_logs/integration/run.log` pass six array-level and four AXI-level matrices. Existing self-checking testbenches compare every 4×4 complex result. They were not changed as part of this software-only update.

## PS UART and board route

The XSA and generated BSP identify PS UART1 as `XPAR_XUARTPS_0_DEVICE_ID` / `XPAR_PS7_UART_1_DEVICE_ID`, base `0xE0001000`, 50 MHz UART clock. The block design enables UART1 on MIO48–49. The ZedBoard connector table maps PS UART1 TX to MIO48 and RX to MIO49, through the USB-UART bridge. Firmware configures 115200 baud, 8-N-1, no flow control.

The [ZedBoard Hardware User Guide v2.2](https://files.digilent.com/resources/programmable-logic/zedboard/ZedBoard_HW_UG_v2_2.pdf) documents J14 as the USB-UART bridge connector through the CY7C64225, with PS UART1 TX on MIO48 and RX on MIO49. The user's COM8 identification was accepted as provided but not independently checked. COM8 was not enumerated or opened. The XSA and BSP checks are saved in `reports/conventional_xsa_interface_audit_20261029.txt`.

## Firmware and packet protocol

Firmware sources are `firmware/vitis_workspace/conventional_uart_server/src/main.c`, `conventional_protocol.c`, and `conventional_protocol.h`. The standalone Cortex-A9 application was built against the current exported XSA platform and generated standalone BSP:

- ELF: `firmware/vitis_workspace/conventional_uart_server/Debug/conventional_uart_server.elf`
- Build script: `tools/build_conventional_uart_server.ps1`
- Build log: `reports/build_conventional_uart_server_20261029.log`
- Build toolchain: Vitis 2022.1 ARM `arm-none-eabi-gcc`; the build log has no compiler warnings or errors.

The protocol is fully specified in `firmware/conventional_uart_server/docs/PROTOCOL.md`. CFP1 uses a 12-byte `CF4X` header, protocol version 1, little-endian fields and payload, and CRC-16/CCITT-FALSE (init `0xFFFF`, polynomial `0x1021`, no reflection, xorout 0, CRC bytes low-first). The request carries two row-major 4×4 complex matrices: 128-byte payload and 142-byte complete frame. Each real and imaginary component is a signed raw int16 Q4.12 value. A successful response carries 64 little-endian AXI words containing the signed 40-bit results: 256-byte payload and 270-byte frame. Error replies have no payload and are 14 bytes. Sequence numbers are echoed. Detailed status codes, length checks, framing, and deadlines are in the protocol document.

The firmware does not print text onto the binary UART stream. It scans for magic, validates version/type/length/status/reserved bytes and CRC, writes the accelerator registers, waits with a bounded timeout, reads the output words, then sends a matching response. It has no retry or deduplication behavior; clients send one request at a time.

## MATLAB offline validation

`conventional_hil_test.m` has separate `offline` and explicit `hil` modes. Offline mode never creates or enumerates a serial port. The HIL exchange is transport-injected for offline tests; only `conventional_hil_run_uart.m` contains serial opening, and it requires an explicit `Port` value.

The final MATLAB R2023a offline run under `results/runs/` passed 31 checks with 0 failures. Two physical HIL checks remain marked blocked by design: an actual UART exchange and FPGA result comparison. The passing checks include twelve deterministic matrices, an independent fixed-point crosscheck, CFP1 CRC vector, request and response framing and roundtrips, malformed frame checks, signed 40-bit result decoding, mock AXI access, injected partial UART writes/reads, bounded timeout behavior, source safety scan, and report write/readback. Exact raw results are compared; the offline protocol reference agrees with a separate MATLAB integer implementation on all test matrices.

Offline invocation:

```matlab
results = conventional_hil_test('offline');
```

It creates a timestamped run under `results/runs/` with CSV, MAT, Markdown, and source-hash files. Offline tests and XSIM logs are software evidence only, not hardware validation.

## Hash manifest and remaining limitation

The current artifact/source hashes are recorded in `reports/conventional_uart_protocol_hashes_20261029.sha256`. It covers the XSA, matching bitstream, built ELF, firmware and MATLAB sources, relevant RTL/XDC, exported platform metadata, the XSA interface audit, and key reports/logs. The original conventional timing-fixed bitstream remains present and unchanged. The original Gauss project, its firmware and bitstream were not modified.

Ready for first physical testing: matched FPGA bitstream and XSA, standalone UART server ELF, documented J14/UART1 route and CFP1 packet format, explicit MATLAB HIL client, and passing offline checks. Still unverified: COM8-to-board identity, actual PS UART operation, target launch/reset behavior, and FPGA results over UART. No board or physical UART was accessed in this work.

