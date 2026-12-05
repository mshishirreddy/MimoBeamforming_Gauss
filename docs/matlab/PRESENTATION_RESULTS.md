# FPGA timing in the MIMO beamforming path

The communication model uses a 4x4 complex Gram matrix to form the dominant transmit beamformer. MATLAB and FPGA were measured on the same seeded perfect-CSI and estimated-CSI matrices.

| Case | MATLAB double (us, median) | MATLAB Q4.12 ref (us, median) | FPGA start-to-done (us, median) | FPGA firmware total (us, median) | Host HIL (ms, median) | Hardware N |
|---|---:|---:|---:|---:|---:|---:|
| Perfect CSI | 1.714 | 287.9 | 0.945 | 48.76 | 63.07 | 10 |
| Estimated CSI | 0.7156 | 110.7 | 0.9405 | 48.76 | 46.9 | 10 |

Global Timer: 333333343 Hz. MATLAB uses 20 samples × 1000 operations per software method/case; total measured elapsed time and average per multiplication are in the technical CSV. FPGA reports medians across 10 independently captured JTAG snapshots per case.

Both FPGA outputs matched the RTL-matched Q4.12 reference exactly for these cases. Differences from double precision reflect fixed-point arithmetic.

Maximum absolute error versus native MATLAB double was 0.000998464 (perfect CSI) and 0.00133392 (estimated CSI); relative Frobenius error was 0.000309169 and 0.000287219, respectively. FPGA-versus-reference maximum absolute error was zero in every captured result.

Interpretation: start-to-done includes PS start-write and polling; firmware total includes AXI-Lite input/output but excludes UART; full HIL includes the host and UART transaction. Software/reference-to-FPGA ratios are reported as scopes, not speedups. Start-to-done is quantized to one timer tick; the repeated hardware distribution is in the technical package. This focused run measures one seeded channel block and not full-model BER/EVM. Details: `TECHNICAL_TIMING_AND_VALIDATION_REPORT.md`.

## Historical full-loop comparison

A separate 2026-11-02 run used the same seed, SNR points, fixed bit budget, and 40 blocks for offline and physical HIL. The offline MIMO loop took 1.5038768 s; the HIL loop took 4.9403271 s over 80 COM8 transactions. Offline/HIL duration ratio was 0.304408 (HIL was 3.2851× the offline duration). This includes host and UART costs and is not an accelerator speedup. The two workflows compared 40,000 bits per CSI case/SNR at 0 and 4 dB; BER counts matched and EVM values were nearly identical. These are historical full-loop results and were not collected during the focused repeated matrix run.

