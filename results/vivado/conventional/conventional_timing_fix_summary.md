# Conventional accelerator timing fix results

Date: 2026-10-28
Project: `C:\FPGA\Minipro\conventional_hil`
Target part: `xc7z020clg484-1`
Clock constraint: 10.000 ns (unchanged)

## Recovery and scope

A recoverable pre-edit copy is at `backup_before_timing_fix_20261028`. Work was confined to this conventional project. The Gauss project, its existing bitstreams, firmware, MATLAB sources, and existing reports were not edited. The original I/O pin constraints and 10 ns clock constraint were not relaxed or changed. No board was programmed and COM8 was not opened.

## Timing evidence and design change

The pre-edit routed path began at `feed_k_reg[1]` and ended at `PE00/acc_imag_out_reg[37]`. Its 11.488 ns data path comprised 8.037 ns logic and 3.451 ns routing. The path crossed feed selection, two cascaded DSP48 stages (about 5.369 ns combined), and ten CARRY4 accumulator levels (about 1.8 ns). This showed a product-to-accumulator same-cycle path as the dominant issue; the accumulator feedback itself was not changed.

The conventional PE now registers the recombined, truncated real and imaginary product terms before accumulation. A paired valid pipeline aligns with those term registers, and the array/controller valid, feed, and drain schedule was adjusted for the new latency (8 drain cycles for six systolic hops plus product capture and accumulation). The multiply/recombine arithmetic, signed Q4.12 `>>> 12` truncation, 16-bit signed input components, 40-bit modular accumulators, output packing, and one-time accumulation per valid term are preserved. The 40-bit accumulator architecture remains unchanged.

After routing, the worst path is now `feed_k_reg[1]` to `PE00/imag_raw/PCIN[0]`, with 8.096 ns data delay (4.555 ns logic, 3.541 ns route) and +0.386 ns slack at 10 ns. It is a feed/control-to-cascaded-DSP input path; the accumulator carry chain is no longer critical. The DSP cascade contributes 3.851 ns and high-fanout/interconnect accounts for much of the remaining delay.

## Verification

- Array comparison: six matrices, all 16 complex results per matrix compared against an independent signed Q4.12 fixed-point reference; pass.
- AXI integration: four matrices (zero, H^H*H, deterministic signed, and Q4.12 boundary values), all 16 complex outputs compared against an independent fixed-point reference; pass.
- Setup: WNS +0.386 ns, TNS 0, 0 failing endpoints.
- Hold: WHS +0.032 ns, THS 0, 0 failing endpoints.
- Routing: 9,060/9,060 routable nets fully routed; zero routing errors.
- DRC: zero errors; 30 warnings (8 DPIP-1 input-pipeline, 22 DPOP-2 MREG-output-pipeline). These are advisory DSP pipelining findings, retained for review; routed timing passes.
- Methodology: zero violations.
- I/O: `report_io` saved for 130 user I/Os; existing assignments and constraints were not changed.
- Bitstream: generated successfully at `bitstream/conventional_accelerator_timing_fixed.bit` after the functional and implementation checks passed. No hardware validation was performed.

## Artifacts

- `reports/conventional_critical_paths.rpt`
- `reports/conventional_implementation_timing.rpt`
- `reports/conventional_implementation_utilization.rpt`
- `reports/conventional_implementation_utilization_hierarchical.rpt`
- `reports/conventional_drc.rpt`
- `reports/conventional_methodology.rpt`
- `reports/conventional_io.rpt`
- `reports/conventional_clock_utilization.rpt`
- `reports/conventional_route_status.rpt`
- `reports/conventional_power.rpt`
- `reports/conventional_routed_no_bit.dcp`
- `reports/source_hashes.sha256` includes SHA-256 hashes for edited RTL/IP sources, testbenches, constraints, generated reports, routed checkpoint, and bitstream.

Vivado implementation reports were produced from the current top-level synthesis checkpoint using explicit `opt_design`, `place_design`, `phys_opt_design`, and `route_design`; bitstream generation was then invoked separately from the resulting routed checkpoint.

Bitgen opened the routed checkpoint with two Board 49-67 critical warnings because the Avnet ZedBoard board-part metadata is unavailable in this Vivado installation. The checkpoint targets xc7z020clg484-1, and bitgen completed with zero errors; no board connection or hardware validation was performed.
