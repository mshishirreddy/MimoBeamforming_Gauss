# Technical timing and validation report

Generated: 2026-11-03 00:14:57  
MATLAB: 9.14.0.2891782 (R2023a) Update 8 (2023a)  
Project: `<repository-root>\gauss_hil`

## Authoritative model and benchmarked operation

`main.m` is the documented workflow entry point; `mimo_beamforming_main.m` is its communication simulation component. Each channel block forms `H'*H` (perfect CSI) and `Hhat'*Hhat` (estimated CSI) for the dominant transmit beamformer. In HIL mode `fpga_gram_hil.m` sends these matrices to the accelerator, checks `gauss_matmul_rtl_reference.m`, and its outputs feed the eigensolver. The standalone `gauss_hil_test.m` is a separate kernel/protocol test.

Cases are the first channel and pilot block for MIMO seed 240517, which is regenerated with the exact first-block RNG sequence in `mimo_beamforming_main.m`. The test compares identical A/B matrices on MATLAB and FPGA. It does not replace or rewrite the communication model. Dated backups and prior `results/runs` are historical only.

Inspected active sources include `main.m`, `mimo_beamforming_main.m`, `mimo_default_config.m`, `benchmark_mimo_operations.m`, `fpga_gram_hil.m`, `gauss_matmul_rtl_reference.m`, `dominant_gram_beamformer.m`, `gauss_hil_test.m`, the Vitis `src/main.c`, and its timing instrumentation report.

## Environment and timer

MATLAB 2023a, Vitis 2022.1, Zynq-7000 ZedBoard, serial COM8 at 115200 baud. The active BSP defines `XPAR_CPU_CORTEXA9_0_CPU_CLK_FREQ_HZ` as 666666687 Hz in `<repository-root>\vitis_workspac\gauss_accelerator\export\gauss_accelerator\sw\gauss_accelerator\standalone_ps7_cortexa9_0\bspinclude\include\xparameters.h`. `xparameters_ps.h` aliases `XPAR_CPU_CORTEXA9_CORE_CLOCK_FREQ_HZ` to that macro. Because `SLEEP_TIMER_BASEADDR` is not defined, `xtime_l.h` selects the Cortex-A9 Global Timer branch and defines `COUNTS_PER_SECOND` as the core clock divided by 2: **333333343 Hz**.

## Measurement method and boundaries

Each MATLAB method is warmed once, then measured in 20 independent samples of 1000 consecutive matrix multiplications. Every sample records total elapsed time and average time per multiplication; the MATLAB batch-loop and function-call overhead is included. Data generation, UART, JTAG, and report generation are outside the software timing. The package reports total operation count, total measured elapsed time, and median, mean, standard deviation, minimum, and maximum per operation.

Each case has 10 successful physical FPGA repetitions using identical input matrices. After every normal response, XSCT halts core 0 in the UART receive wait, reads that transaction's firmware globals, then resumes it. The firmware intervals are: input first through last input register write; start-to-done from immediately before the start register write through completion detection; output from before the first result read through final packing; total from first input write through final result packing. AXI-Lite access and PS polling are included. UART receive/CRC/response and MATLAB work are excluded. Start-to-done is not a pure RTL cycle count. Its resolution is one Global Timer tick (~3.000 ns); the repeated-sample distribution is reported.

## Case results

| Case | MATLAB double median (us) | MATLAB Q4.12 reference median (us) | FPGA start-to-done median (us) | Firmware total median (us) | Host HIL median (ms) | Hardware N | RTL max abs error | Double max abs error |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Perfect CSI | 1.7145 | 287.889 | 0.945 | 48.7605 | 63.0711 | 10 | 0 | 0.000998464 |
| Estimated CSI | 0.71555 | 110.737 | 0.9405 | 48.756 | 46.8978 | 10 | 0 | 0.00133392 |

Firmware phase and boundary measurements (timer ticks; microseconds):

| Case | Input | Start-to-done | Output | Total | Input-to-start gap | Done-to-output gap |
|---|---:|---:|---:|---:|---:|---:|
| Perfect CSI | 6221.000 / 18.663 | 315.000 / 0.945 | 9659.500 / 28.9785 | 16253.500 / 48.7605 | 20.000 / 0.06 | 33.000 / 0.099 |
| Estimated CSI | 6220.500 / 18.6615 | 313.500 / 0.9405 | 9664.500 / 28.9935 | 16252.000 / 48.756 | 20.000 / 0.06 | 33.000 / 0.099 |

Software timing statistics (seconds per operation):

| Case | Method | Samples | Reps/sample | Total operations | Total elapsed (s) | Median (s/op) | Mean (s/op) | Std dev | Min | Max |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| MIMO_SEED240517_BLOCK001_PERFECT_GRAM | MATLAB complex double A*B | 20 | 1000 | 20000 | 0.0389873 | 1.7145e-06 | 1.949365e-06 | 1.1151823e-06 | 8.066e-07 | 4.3644e-06 |
| MIMO_SEED240517_BLOCK001_PERFECT_GRAM | MATLAB RTL-matched Q4.12 reference | 20 | 1000 | 20000 | 5.4353332 | 0.00028788915 | 0.00027176666 | 0.000111360751 | 0.0001126917 | 0.0004880967 |
| MIMO_SEED240517_BLOCK001_ESTIMATED_GRAM | MATLAB complex double A*B | 20 | 1000 | 20000 | 0.0162443 | 7.1555e-07 | 8.12215e-07 | 2.42970906e-07 | 5.784e-07 | 1.4043e-06 |
| MIMO_SEED240517_BLOCK001_ESTIMATED_GRAM | MATLAB RTL-matched Q4.12 reference | 20 | 1000 | 20000 | 2.3281379 | 0.00011073745 | 0.000116406895 | 2.12857112e-05 | 9.24698e-05 | 0.0001763152 |

Hardware sample distributions (ticks):

| Case | Metric | N | Median | Std dev | Min | Max |
|---|---|---:|---:|---:|---:|---:|
| Perfect CSI | Input | 10 | 6221.000 | 20.930 | 6167.000 | 6244.000 |
| Perfect CSI | Start-to-done | 10 | 315.000 | 11.745 | 278.000 | 316.000 |
| Perfect CSI | Output | 10 | 9659.500 | 21.175 | 9595.000 | 9668.000 |
| Perfect CSI | Total | 10 | 16253.500 | 51.390 | 16095.000 | 16274.000 |
| Perfect CSI | Input-to-start gap | 10 | 20.000 | 0.949 | 20.000 | 23.000 |
| Perfect CSI | Done-to-output gap | 10 | 33.000 | 0.316 | 32.000 | 33.000 |
| Estimated CSI | Input | 10 | 6220.500 | 5.850 | 6218.000 | 6235.000 |
| Estimated CSI | Start-to-done | 10 | 313.500 | 26.114 | 252.000 | 323.000 |
| Estimated CSI | Output | 10 | 9664.500 | 4.175 | 9658.000 | 9671.000 |
| Estimated CSI | Total | 10 | 16252.000 | 23.986 | 16188.000 | 16258.000 |
| Estimated CSI | Input-to-start gap | 10 | 20.000 | 0.000 | 20.000 | 20.000 |
| Estimated CSI | Done-to-output gap | 10 | 33.000 | 0.000 | 33.000 | 33.000 |

Host HIL call duration per case (seconds):

| Case | N | Median | Mean | Std dev | Min | Max |
|---|---:|---:|---:|---:|---:|---:|
| Perfect CSI | 10 | 0.06307115 | 0.0872841 | 0.057453579 | 0.0475892 | 0.222129 |
| Estimated CSI | 10 | 0.04689775 | 0.04774259 | 0.00447236245 | 0.0423539 | 0.0578717 |


- Perfect CSI median phase ticks are input/start/output = 6221.000/315.000/9659.500; median gaps = 20.000/33.000; median total = 16253.500 ticks. Every raw sample satisfied phase sum + gaps = total. Software-reference median divided by start-to-done / firmware total / host HIL median = 304.645 / 5.90415 / 0.00456451; these are scope ratios, not end-to-end speedups.
- Estimated CSI median phase ticks are input/start/output = 6220.500/313.500/9664.500; median gaps = 20.000/33.000; median total = 16252.000 ticks. Every raw sample satisfied phase sum + gaps = total. Software-reference median divided by start-to-done / firmware total / host HIL median = 117.743 / 2.27126 / 0.00236125; these are scope ratios, not end-to-end speedups.

For the previously noted sample, 6,481 + 253 + 9,523 = 16,257 phase ticks versus 16,278 total ticks, leaving 21 ticks. The source timestamps the three phases as separate intervals, so the total also includes the two gaps between those intervals. The historical values did not include saved gap globals, so the 21-tick combined gap cannot be split retrospectively. In this run, both gap globals were read directly and phase sum + gaps equals total for each case.


Ratio definitions: (A) software arithmetic comparison = Q4.12 reference median / FPGA start-to-done median; numerator includes the complete software reference multiplication, while denominator includes processor start-register write and completion polling only. (B) offloading comparison = Q4.12 reference median / firmware total median; denominator includes input writes, start/poll, and output reading/packing but excludes UART. (C) host-call comparison = Q4.12 reference median / host HIL call median; denominator includes MATLAB request preparation, serial write/read, UART, device work, decoding, and scheduling. These ratios compare different scopes and are not end-to-end speedups. The per-case values are 304.645 / 5.90415 / 0.00456451 (perfect CSI) and 117.743 / 2.27126 / 0.00236125 (estimated CSI).

## Output error details

| Case | FPGA vs RTL max abs | Native double vs Q4.12 max abs | RMSE | Relative Frobenius error | Channel NMSE | Beamformer projector gap | Effective-gain difference |
|---|---:|---:|---:|---:|---:|---:|---:|
| Perfect CSI | 0 | 0.000998463939 | 0.000781431162 | 0.000309168831 | 0 | 0.000193941162 | 1.12578459e-7 |
| Estimated CSI | 0 | 0.001333917702 | 0.000742708600 | 0.000287218864 | 0.0134435288 | 0.000205039629 | 0.000192557814 |

FPGA/reference maximum absolute error is zero for every captured repeated result. Native double and Q4.12 results are not equal: the listed errors quantify fixed-point input quantization and RTL product truncation. Relative Frobenius error is `norm(double-reference,'fro')/norm(reference,'fro')`. Channel NMSE and beamformer metrics describe this one seeded channel block only.

## Historical full MIMO-loop comparison (2026-11-02)

A separate earlier compare run used the same seed, SNR points, and fixed bit budget for the offline and physical COM8 HIL workflows: 40 blocks in each and 80 HIL transactions. The measured MIMO-loop durations were 1.5038768 s offline and 4.9403271 s HIL. Offline/HIL duration ratio was 0.304408; the HIL loop took 3.2851 times the offline duration. This full-loop HIL duration includes host and UART costs and is not an accelerator-only comparison. These are single-run historical values, not part of the repeated focused matrix run. At 0 and 4 dB, the run compared 40,000 bits per CSI case/SNR; BER counts matched and EVM values were nearly identical. Source artifacts: `results/runs/20261102_235522_compare/offline/mimo_run_stats.csv`, `results/runs/20261102_235522_compare/hil/mimo_run_stats.csv`, and `results/runs/20261102_235522_compare/offline_hil_comparison.csv`.

## Numerical and downstream communication checks

Each FPGA output matched the RTL Q4.12 reference exactly for the same matrices. Double-precision differences are reported above as maximum absolute error, RMSE, and relative Frobenius error; exact floating-point equality is not expected. The RTL reference accumulators were checked against signed 40-bit range.

Per case, the focused run includes channel-estimation NMSE, phase-invariant beamformer projector gap, and effective gain on the physical channel. These are one seeded block, not an average. BER/EVM and full communication-model runtime were not remeasured in this focused run; the historical compare result above remains separately identified.

## Files and reproduction

Data: `<repository-root>\gauss_hil\results\timing_comparison\20261103_001228` (`case_comparison.csv`, `software_timing_samples.csv`, `software_timing_summary.csv`, `hardware_timing_samples.csv`, `gram_inputs.csv`, `gram_outputs.csv`, `gram_timing_comparison.mat`, and one XSCT snapshot per hardware repetition).

Run in MATLAB R2023a: `cd('<repository-root>/gauss_hil'); run_gram_timing_comparison();`. COM8 must be free; matching firmware and the Vitis XSCT/hw_server JTAG connection must be active, with no breakpoint stopping the response path.

The test measured 20 device transactions (10 per case), plus 20 software samples × 1000 operations per method/case. Existing main-model code and tests remain unchanged; no files in `conventional_hil` were modified.

