# Conventional implementation blocker

## Status

The isolated conventional RTL passed the array/reference and AXI integration simulations, and Vivado synthesis completed. Placement and routing also completed, with zero unrouted nets and zero DRC errors. The routed design **failed setup timing** at the inherited 10 ns / 100 MHz clock target. Per the project instructions, hardware programming and UART testing were stopped at this critical failure. No conventional bitstream was generated, the ZedBoard was not programmed, and COM8 was not accessed.

## Timing failure

- Routed WNS: **-1.770 ns**.
- Routed TNS: **-160.051 ns**, with **323 / 15,132** failing setup endpoints.
- WHS: **+0.048 ns**, with zero hold failures.
- Critical path: `feed_k_reg[1]` to `PE00/acc_imag_out_reg[37]`; data path delay **11.488 ns**, 15 logic levels, including two DSP48E1 stages and ten CARRY4 stages.
- The path begins at the feed/scheduling control register, passes through operand selection and DSP arithmetic, then through the 40-bit accumulator carry chain. The conventional PE has combinational real/imaginary product arithmetic directly feeding accumulation, without DSP input/output pipeline registers. This is the likely architectural source of the violation.
- No timing constraint or package-pin assignment was changed.

## Resources and checks

Post-placement integrated conventional system: 3,226 LUTs, 4,802 registers, 64 DSPs, 0 BRAM tiles. One 100 MHz FPGA clock is present. The routed netlist used 0 bonded PL IOBs; operands/results remain internal to the AXI-connected design.

DRC: 0 errors, 72 warnings (8 DPIP-1 input-pipelining, 32 DPOP-1 PREG, 32 DPOP-2 MREG). Methodology: 50 TIMING-16 large-setup warnings. Router: 9,051 routable nets fully routed, zero routing errors. Timing is a critical failure despite successful routing and zero DRC errors.

Against the saved Gauss integrated-system baseline (4,805 LUTs, 7,752 registers, 48 DSPs, 0 BRAM, WNS +0.491 ns, WHS +0.013 ns), these counts indicate lower LUT/register use but 16 more DSPs; timing does not meet the same 10 ns target. Conventional counts are post-placement integrated-system counts and the comparison should retain that stage caveat. No hardware latency data exists for this variant.

## Safest next fix

Pipeline the conventional multiply/complex-product datapath and accumulator boundary in the cloned design, with a corresponding valid/accumulate pipeline and adjusted feed/drain schedule. Preserve Q4.12 truncation, signed widths, 40-bit wrap behavior, matrix ordering, AXI register map, pin constraints, and the existing 10 ns clock. Then rerun both self-checking simulations, synthesis, and full routed timing/DRC before reconsidering hardware access. Do not use the current run output for programming.

## Preserved recovery image

Original Gauss bitstream: `<repository-root>\nextstep\nextstep.runs\impl_1\gauss_accelerator_bd_wrapper.bit`

SHA256: `795D9EEF310B94982D4353FD6A01C4401CDB60C4A09A4DACBFBC022073C6C973`

The byte-identical backup is at `<repository-root>\conventional_hil\backup_before_changes\nextstep\nextstep.runs\impl_1\gauss_accelerator_bd_wrapper.bit`. The original project, RTL, firmware, MATLAB project, and original bitstream were not modified. No recovery action was needed because the board was never programmed.

## Report files

See `reports\conventional_*` for the copied routed timing, DRC, methodology, I/O, clock, route-status, power, post-placement utilization and synthesis reports. The full implementation console log is `reports\conventional_implementation_console.log`; source comparison hashes are in `comparison_source_hashes.json`.

