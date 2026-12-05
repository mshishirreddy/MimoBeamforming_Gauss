# MATLAB Project File Guide

This guide describes the MATLAB code in `gauss_hil`. All active `.m` files in this folder are **functions**, not MATLAB scripts. Use `main.m` for managed runs; it creates a unique output directory under `results/runs/` for every invocation. The component functions that accept an `outputDir` can overwrite files if called directly with an existing output folder.

## Recommended run commands

From MATLAB R2023a:

```matlab
cd('<repository-root>/gauss_hil');
main                         % full-model FPGA-in-the-loop run (COM8)
main('quick')
main('full')
main('experiment')           % explicit offline experiment
offlineOptions = struct('includeSiso',false,'includeLs',false, ...
    'includeConditionalReference',false,'includeBeamformingGain',false, ...
    'includeFixedPointSqnr',false,'includeFixedPointMimo',false);
main('experiment',offlineOptions) % BER/EVM sweep plus software timing benchmark
compareCfg = struct('EbN0_dB',[0 4],'maxBits',40000,'frameBits',2000);
main('compare',compareCfg) % explicit fixed-budget physical HIL comparison
fixedOnly = struct('includeSiso',false,'includeLs',false, ...
    'includeConditionalReference',false,'includeBeamformingGain',false, ...
    'includeFixedPointSqnr',false,'includeFixedPointMimo',true);
main('experiment',fixedOnly) % one float baseline plus paired fixed-point run
```

No-argument `main` defaults to the full physical FPGA-in-the-loop MIMO BER/EVM flow, with communication diagnostics collected from those same frames. It requires the configured UART link (default COM8 at 115200 baud). Pass `struct('communicationDiagnostics',struct('enabled',false))` as the second argument to `main('hil',options)` to omit the optional reports while retaining BER/EVM. `quick` runs deterministic model checks without COM access. `full` runs the complete existing validation suite offline. `experiment` is the explicit offline MIMO BER/EVM simulation plus only those optional analyses enabled in `main.m`'s `experimentOptions` block or passed in an options structure. `hil` uses the default 0:2:12 dB, 200-error target, and 2,000,000-bit cap. `compare` explicitly runs offline and physical HIL with the same seed and a fixed per-SNR budget, then compares BER/EVM plus phase-invariant beamformer projectors and effective gain. Each invocation gets a separate directory and report. The full suite can also be run directly with `run_validation`.

For a focused comparison of the first seeded perfect-CSI and estimated-CSI Gram operations, run `run_gram_timing_comparison()`. By default it performs 20 MATLAB samples × 1,000 repeated operations per method/case and 10 physical FPGA transactions per case, capturing firmware timing globals over JTAG after each response. It uses the existing binary protocol, saves per-sample software/hardware CSV and MAT data under `results/timing_comparison/<timestamp>/`, and updates the technical and presentation reports at the project root. This focused runner does not itself run the full BER/EVM simulation.

## MATLAB file inventory

| Filename | Purpose in plain English | Type | Dependencies | Run directly? | Outputs |
|---|---|---|---|---|---|
| `main.m` | Single user entry point; no-argument call runs full-model FPGA HIL with BER/EVM and same-run communication diagnostics. Explicit modes retain validation, offline experiment, and comparison workflows. | Function | `mimo_default_config`, `run_validation`, validation and analysis functions, shared helpers | **Yes — recommended** | Unique `results/runs/<timestamp>_<mode>/` with summary `.md/.csv/.mat`, benchmark/comparison tables, logs, plots, and selected analysis artifacts |
| `run_validation.m` | Runs the comprehensive deterministic, SISO, LS, MIMO, conditional-reference, gain, and fixed-point validation sequence. | Function | Most model, validation, and analysis helpers | Yes — full suite; no-argument call uses a unique run folder | Full data, plots, `validation_run.log`, `VALIDATION_REPORT.md`, and run summaries |
| `validate_mimo_model.m` | Checks QPSK mapping, noise power, beamformer behavior, conditional BER, reproducibility, mock HIL, offline/HIL fairness, benchmark fields, EVM, Q4.12 rules, SQNR, pilots, and LS dimensions. | Function | QPSK, BER, beamforming, EVM, fixed-point, pilot, LS, comparison, benchmark, SISO/MIMO helpers | Yes — preferably via `main('quick')`; no physical serial access | Check table; CSV/MAT if an output folder is supplied |
| `mimo_beamforming_main.m` | Main paired single-stream 4×4 MIMO QPSK BER/EVM simulation; supports diagnostics in offline or HIL mode and records Gram, eigen, serial, and phase-invariant accuracy timings. | Function | Configuration, pilot/LS, Gram eigensolver, QPSK, equalizer, EVM, Wilson interval; optional HIL transport | Optional component; prefer `main` for default full-model HIL or `main('experiment')` for offline | BER/EVM CSV and MAT tables, plots, communication diagnostics, and operation/reference timing data |
| `benchmark_mimo_operations.m` | Uses seeded inputs and MATLAB `timeit` to measure double matrix multiplication, RTL-matched Q4.12 reference multiplication, and Gram eigenvector time; summarizes serial timing without claiming FPGA-only latency. | Function | Configuration, pilots, LS, `timeit`, RTL reference, Gram eigensolver | Usually run via `main('experiment')`, `main('hil')`, or `main('compare')` | Benchmark metrics/table included in `accelerator_benchmark.csv/.mat` |
| `run_gram_timing_comparison.m` | Times matched native MATLAB, RTL-matched Q4.12, and FPGA perfect-CSI/estimated-CSI 4×4 Gram cases from the first seeded channel block; checks repeated output equality and captures one JTAG timing snapshot per transaction. | Function | MATLAB, serial-port support, XSCT/hw_server, active Vitis ELF/BSP, Gram/RTL helpers | Yes — explicit hardware runner; requires COM8 and board | `results/timing_comparison/<timestamp>/` with total/per-operation software samples, per-transaction hardware timing, inputs/outputs CSVs, MAT result, individual XSCT captures; refreshes both root timing reports |
| `compare_offline_hil_results.m` | Checks matching seed, budgets, tested bits, and channel blocks, then compares paired BER/EVM and phase-invariant projector/effective-gain metrics. | Function | MIMO result/EVM tables and run statistics | Prefer via explicit `main('compare')`; also exercised with mock in `main('quick')` | Comparison result structure/table; CSV/MAT under managed compare runs |
| `mimo_default_config.m` | Central defaults for signal sizes, SNRs, bit budgets, seeds, pilots, and fixed-point settings. | Function | None | No — called by runners and components | Configuration structure only |
| `siso_rayleigh_validation.m` | Simulates coherent QPSK over iid Rayleigh fading and compares against analytical BER. | Function | Configuration, QPSK mapper/demapper, Wilson interval | Optional component; prefer `main` with `includeSiso=true` | BER CSV/MAT and PNG plot |
| `ls_estimator_validation.m` | Measures pooled LS channel-estimation NMSE over pilot SNR and channel realizations. | Function | Configuration, pilot helper, Rayleigh channel, LS estimator | Optional component; prefer `main` with `includeLs=true` | NMSE CSV/MAT and two PNG plots |
| `mimo_conditional_reference.m` | Computes an independent Monte Carlo average of fixed-channel conditional MIMO BER, with split-half checks. | Function | Configuration, pilot/LS, SVD, conditional QPSK BER, Wilson interval | Optional and expensive; prefer `main` with `includeConditionalReference=true` | Reference CSV/MAT and PNG plot |
| `beamforming_gain_evaluation.m` | Compares total receive-array gain for perfect CSI, estimated CSI, and equal-phase beamformers. | Function | Configuration, pilot/LS, Rayleigh channel, SVD | Optional; prefer `main` with `includeBeamformingGain=true` | Gain CSV/MAT and PNG plot |
| `fixed_point_quantization_sweep.m` | Measures quantization-only SQNR, constellation error, and error versus magnitude. | Function | Configuration, QPSK mapper, complex quantizer | Optional; prefer `main` with `includeFixedPointSqnr=true` | SQNR/constellation CSV and MAT data; three PNG plots |
| `fixed_point_mimo_evaluation.m` | Compares floating and selected-boundary Q4.12 MIMO results using common physical H, pilot observation, bits, and per-case noise. Physical propagation always uses full-precision H. | Function | Configuration, QPSK, SVD, LS, equalizer, EVM, quantizer, Wilson interval | Optional and relatively expensive; prefer `main` with `includeFixedPointMimo=true` | Fixed-point BER/EVM/boundary CSV, MAT data with pairing audit, and BER plot |
| `fixed_point_sqnr.m` | Calculates measured signal-to-quantization-noise ratio. | Function | None | No — helper | SQNR and power values only |
| `quantize_complex.m` | Applies component-wise signed fixed-point rounding and saturation or wrapping. | Function | None | No — helper | Quantized values and statistics only |
| `evm_metrics.m` | Calculates raw and scalar gain/phase-corrected RMS EVM. | Function | None | No — helper | EVM metrics structure |
| `conditional_qpsk_ber.m` | Calculates QPSK BER for specified fixed effective channels and noise power. | Function | MATLAB `erfc` | No — helper | BER scalar/vector |
| `make_orthogonal_pilots.m` | Creates the orthogonal pilot matrix and fixed ensemble pilot-noise variance. | Function | None | No — helper | Pilot matrix and noise variance |
| `ls_channel_estimate.m` | Estimates the MIMO channel from pilot observations and known pilot matrix. | Function | Matrix operations | No — helper | Channel estimate |
| `rayleigh_channel.m` | Generates an iid unit-average-power complex Rayleigh channel matrix. | Function | MATLAB random-number generator | No — helper | Channel matrix |
| `dominant_gram_beamformer.m` | Returns the dominant unit-norm eigenvector of a Hermitian Gram matrix. | Function | MATLAB `eig` | No — helper | Beamformer vector and optional Gram gain |
| `gauss_matmul_rtl_reference.m` | Computes the accelerator's Q4.12 Gauss product including per-product arithmetic shifts. | Function | MATLAB integer arithmetic | No — HIL/reference helper | Complex matrix result and signed 40-bit accumulators |
| `fpga_gram_hil.m` | Sends one GM4X matrix product, validates GR4X/CRC/status, and decodes row-major signed 40-bit results; returns host phase timings and the 8N1 wire-time floor. | Function | MATLAB serial-port support or injected mock transport; running board firmware for hardware mode | No — called only by explicit HIL mode or serial mocks | Gram matrix, end-to-end transaction time, and timing breakdown; response-read time is not FPGA-only |
| `linear_equalize.m` | Applies matched-filter combining and scalar equalization to received samples. | Function | Matrix operations | No — helper | Equalized symbols |
| `qpsk_mod.m` | Maps input bits to the project's Gray-coded, unit-energy QPSK convention. | Function | None | No — helper | Complex QPSK symbols |
| `qpsk_demod.m` | Hard-demaps symbols using the matching I/Q bit convention. | Function | None | No — helper | Bit vector |
| `wilson_interval.m` | Calculates two-sided Wilson score confidence intervals for measured proportions. | Function | None; uses the project's fixed 95% normal quantile | No — helper | Lower and upper interval values |
| `gauss_hil_test.m` | Sends and checks the accelerator's hardware-in-the-loop test over a serial port. | Function | MATLAB serial-port support, programmed FPGA, running firmware, board/port setup | **No — separate hardware test only** | UART/serial test output; may interact with physical hardware |

## Dependencies and run boundaries

- The model uses the centralized, deterministic seeds in `mimo_default_config.m`. Simulation functions preserve the caller's random-number-generator state.
- No-argument `main` selects physical HIL. It generates the run directory and configures its project-root path before invoking the paired MIMO workflow. It does not fall back to offline mode if serial setup or protocol validation fails.
- `main('experiment')` always runs the offline MIMO BER/EVM simulation once. Fixed-point comparison replays those seeded input draws and reuses baseline floating-point counts; it does not run a second floating-point MIMO branch.
- Fixed-point MIMO pilots are observed as `Yp=H*X+Np`, and data samples are propagated as `H*w*s+n` using the common full-precision physical `H`. The `perfectChannelInput` boundary quantizes only the digital matrix supplied to the perfect-CSI SVD; the legacy configuration field `channel` aliases that boundary.
- `fixed_point_quantization_sweep.m` is noise-free. `fixed_point_mimo_evaluation.m` quantizes only selected boundaries and performs LS estimation, SVD, matrix operations, and equalization in double precision between them; it is not a bit-accurate FPGA model.
- `gauss_hil_test.m` remains an independent 100-case hardware test. It is not changed or automatically executed; only `main`, explicit `main('hil')`, and `main('compare')` open the serial port for communication-system HIL runs.
- The default 0:2:12 dB sweep uses a 200-error target and 2,000,000-bit cap per SNR. Unique output directories make reruns safe; interruption restarts from the beginning because no per-SNR checkpoint format exists.
- The HIL protocol has no FPGA cycle counter. Device computation time and compute-only speedup are unavailable. Host packet preparation/write/read/decode and a theoretical UART wire-time lower bound are reported separately; blocking read still combines FPGA work, UART transfer, and host scheduling.
- The separate FPGA/Vivado/Vitis/firmware/HITL project is not part of this MATLAB file inventory and is not modified by the workflow.

## Other project files and existing data

- `README.md` contains model conventions and run instructions.
- `VALIDATION_REPORT.md` and the files already in `results/` are retained historical outputs. New runs write below `results/runs/` rather than replacing them.
- `TECHNICAL_TIMING_AND_VALIDATION_REPORT.md` and `PRESENTATION_RESULTS.md` summarize the most recently completed focused timing comparison; per-run raw results remain in `results/timing_comparison/`.
- `mimo_default_config.m` is the only centralized MATLAB configuration function found; there is no separate MATLAB project configuration file.
- `gauss_hil_test.asv` is a MATLAB autosave/backup file, not an active `.m` entry point. It is preserved.
- Existing `logs/` content and image/reference files are not generated by or overwritten by the new runner.

