# Results provenance

## Vivado reports retained

- Gauss: results/vivado/gauss/implementation_utilization.rpt, implementation_timing.rpt, synthesis_utilization.rpt, synthesis_timing.rpt, plus selected routed run reports under run_reports/.
- Conventional: results/vivado/conventional/ contains synthesis/implementation utilization, timing, power, clock, DRC, methodology, route-status, and I/O reports, plus the timing-fix report and source-hash manifest.
- Both report sets target xc7z020clg484-1 and identify a routed implementation. The Gauss summary is dated 2026-10-18; the conventional timing-fixed summary is dated 2026-10-28.

The reports are retained as measured. The README table quotes their whole-design routed values: Gauss 48 DSP48, 4,805 LUT, 7,752 registers, +0.491 ns WNS, 1.835 W total power; conventional 64 DSP48, 3,240 LUT, 4,763 registers, +0.386 ns WNS, 1.788 W total power. The power reports say Medium confidence.

These are different project snapshots. The conventional report follows a timing-oriented pipeline change, and the Gauss report is from an earlier date. Thus 48 versus 64 is the saved result difference, but it is not a same-revision controlled comparison. A fair new comparison should use matched source revisions, constraints, Vivado settings, and implementation stages.

## HIL evidence retained

- Gauss: latest saved HIL run, 20261130_074538_hil, with Markdown/CSV summaries, configuration, BER/EVM, channel-estimation, effective-gain, accelerator-benchmark, and FPGA-versus-MATLAB validation CSVs.
- Conventional: latest saved HIL package, hil_20261029_234632_546, with summary, test-results CSV, and source hashes.
- Large generated MAT diagnostics, plots, logs, and older repeated run folders are not copied.

The Gauss HIL summary reports 1,400 serial transactions and about 45.7 ms mean end-to-end transaction time. The firmware protocol has no FPGA cycle counter; this latency includes the host/UART path and cannot be attributed to FPGA computation.

## Redacted metadata

Copied Vivado reports retain their measured values and tool/design information. Host labels and absolute local output paths in report headers are redacted in the repository copies. The source workspace copies are unchanged.

