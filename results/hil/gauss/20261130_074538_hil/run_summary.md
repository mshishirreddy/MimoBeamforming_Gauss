# MATLAB workflow run: hil

**Status:** PASS  
**Started:** 2026-11-30 07:45:38  
**Runtime:** 224.7 seconds  
**Output directory:** `C:\FPGA\Minipro\gauss_hil\results\runs\20261130_074538_hil`

## Stages

| Stage | Status | Runtime (s) | Details |
|---|---|---:|---|
| FPGA-in-the-loop MIMO BER and EVM simulation | PASS | 98.97 | Full communication-model HIL; FPGA GM4X computes H'*H and Hhat'*Hhat used for beamforming. BER/EVM and diagnostics reuse the same frames. |
| Physical FPGA matrix and application validation | PASS | 124.36 | Runs paired perfect/estimated CSI accuracy and communication validation using the physical FPGA; two transactions per realization. |
| Software and HIL timing benchmark | PASS | 1.38 | Separates host protocol calls and UART wire-time floor from end-to-end transaction latency. |

## Key metrics

### MIMO BER

| Eb/N0 (dB) | Perfect errors/bits | Perfect BER | Estimated errors/bits | Estimated BER |
|---:|---:|---:|---:|---:|
| 0 | 107/2000000 | 5.35e-05 | 142/2000000 | 7.1e-05 |
| 2 | 5/2000000 | 2.5e-06 | 9/2000000 | 4.5e-06 |
| 4 | 0/2000000 | 0 | 1/2000000 | 5e-07 |
| 6 | 0/2000000 | 0 | 0/2000000 | 0 |
| 8 | 0/2000000 | 0 | 0/2000000 | 0 |
| 10 | 0/2000000 | 0 | 0/2000000 | 0 |
| 12 | 0/2000000 | 0 | 0/2000000 | 0 |

At least one BER row has zero observed errors. Its listed value is 0/N for the finite tested sample; this is not evidence that true BER is zero.

### EVM

| Eb/N0 (dB) | Perfect raw EVM (%) | Perfect corrected EVM (%) | Estimated raw EVM (%) | Estimated corrected EVM (%) |
|---:|---:|---:|---:|---:|
| 0 | 23.583 | 23.582 | 23.758 | 23.712 |
| 2 | 18.996 | 18.994 | 19.415 | 19.16 |
| 4 | 14.648 | 14.649 | 14.954 | 14.727 |
| 6 | 11.79 | 11.791 | 12.211 | 11.844 |
| 8 | 9.3084 | 9.3074 | 9.9245 | 9.3657 |
| 10 | 7.5357 | 7.5352 | 8.3212 | 7.5759 |
| 12 | 6.0105 | 6.0107 | 6.9785 | 6.0491 |

### MIMO accelerator timing and comparison

| Mode | Transport | Port | Blocks | Transactions | Serial transaction time (s) | Mean transaction (s) | Eigen time (s) | MIMO loop time (s) | Max error vs RTL | Max error vs double | Max Hermitian skew |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| hil | serial | COM8 | 700 | 1400 | 63.9532 | 0.0456808 | 0.116058 | 70.6559 | 0 | 0.00194515 | 0.000976562 |

MIMO configuration: seed 240517; SNR points [0 2 4 6 8 10 12] dB; target 200 errors; maximum 2000000 bits per SNR; frame 20000 bits.
Physical serial link: COM8 at 115200 baud.

HIL timing detail per transaction (seconds): request preparation 0.000909179, write call 0.00285347, blocking response read 0.04015, response validation/decode 0.00155161, estimated 8N1 wire floor 0.0344618. The blocking read includes device work, response transfer, and host scheduling.
Phase-invariant HIL versus double Gram comparison: maximum projector gap 0.00170574; maximum effective-gain difference 0.000767688.

### Performance benchmark

| Metric | Value | Units | Definition |
|---|---:|---|---|
| Software double complex 4x4 matrix multiply | 6.25846e-07 | seconds | Average of batched timeit measurements per operation for seeded perfect/estimated complex 4x4 Gram products. |
| Software RTL-matched Q4.12 Gauss reference | 7.2455383e-05 | seconds | Average of batched timeit measurements per operation for seeded perfect/estimated RTL-matched Q4.12 Gauss products. |
| Software Gram eigenvector solve | 1.9669883e-05 | seconds | Average of batched timeit measurements per operation for both seeded 4x4 Gram eigenvectors. |
| Observed software Gram operations in workflow | 0.016875 | seconds | Measured duration of the matrix products inside the BER/EVM loop. |
| Observed RTL-reference time in workflow | 0.2430936 | seconds | Measured duration of the bit-accurate software reference calls in HIL mode. |
| Observed selected eigenvector time in workflow | 0.1160584 | seconds | Total selected-beamformer eigensolve time in the MIMO loop. |
| HIL double-reference eigenvector time | 0.023024 | seconds | Additional HIL-only double-Gram eigensolves used for phase-invariant accuracy comparison. |
| FPGA computation latency | NaN | seconds | Unavailable: GM4X/GR4X has no FPGA cycle counter. |
| Mean end-to-end HIL transaction | 0.045680825 | seconds | Complete MATLAB call time from request preparation through response decode. |
| Total end-to-end HIL transaction time | 63.953156 | seconds | Sum of complete serial transaction call times for this run. |
| HIL transactions completed | 1400 | transactions | Number of physical serial transactions; mock transactions are not counted as HIL. |
| UART baud rate | 115200 | baud | Configured UART baud rate from the serialport connection. |
| UART request bytes | 134 | bytes | Fixed GM4X request packet size including 6 protocol bytes. |
| UART response bytes | 263 | bytes | Fixed GR4X response size including header, status, and CRC. |
| UART protocol overhead bytes | 13 | bytes | Combined request and response framing/status/CRC bytes. |
| Host request preparation per transaction | 0.00090917879 | seconds | Host-side Q4.12 packet creation and request CRC calculation. |
| Host serial write call per transaction | 0.0028534664 | seconds | Elapsed MATLAB call around serialport write; not a wire-time measurement. |
| Blocking response read per transaction | 0.04015003 | seconds | Elapsed MATLAB read call; includes device work, UART response, and host scheduling. |
| Host response validation and decode per transaction | 0.0015516074 | seconds | Host-side response length/header/status/CRC checks and signed result decode. |
| Estimated minimum UART wire time per transaction | 0.034461806 | seconds | 8N1 byte-time lower bound from 134 request plus 263 response bytes at the configured baud. |
| Software-reference / HIL end-to-end speedup | 0.0015861225 | ratio | Software RTL-matched reference time divided by full serial transaction time; communication is included. |
| Compute-only speedup | NaN | ratio | Unavailable because FPGA computation time cannot be separated from the protocol response. |
| Overall workflow runtime | 224.74328 | seconds | Top-level workflow elapsed time, including simulation and benchmark stages. |

## Limitations

Zero observed BER errors are finite observations over the listed tested bits; they do not establish a true BER of zero. No interferers are modeled, so post-combiner values are received SNR rather than SINR.

The fixed-point experiment quantizes selected boundaries while using double-precision arithmetic between them. It is not a bit-accurate FPGA simulation.
The GM4X/GR4X response has no FPGA cycle counter. A serial transaction is end-to-end and includes host protocol handling, UART transfer, device work, and scheduling; it is not FPGA computation latency. No compute-only speedup is claimed.
This run performed serial hardware-in-the-loop transactions. A successful summary confirms the FPGA Gram matrices matched the RTL-matched Q4.12 reference for the transactions in this run.

## Artifacts

- [CSV run summary](run_summary.csv)
- MATLAB summary MAT output is omitted from this curated repository copy
- Simulation output files, plots, and tables are in this directory.
- Same-run MIMO communication diagnostics: [metrics report](mimo_communication_metrics.md).
- FPGA numerical/application validation: [report](fpga_validation/fpga_validation_report.md), [summary CSV](fpga_validation/matrix_accuracy_summary.csv), and FPGA validation MAT output is omitted from this curated repository copy.
- Validation covered 1000 channel matrices and 2000 physical FPGA transactions.
- [Performance benchmark CSV](accelerator_benchmark.csv) and accelerator benchmark MAT output is omitted from this curated repository copy.


