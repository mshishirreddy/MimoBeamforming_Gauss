# FPGA matrix accuracy and MIMO validation

Status: **PASS**. Seed `240526`; channel realizations `1000`; physical transactions `2000`; pilot SNR 20 dB; data Eb/N0 `[0 2 4 6 8 10 12]` dB.

## Matrix accuracy

| CSI | Mean max absolute error | Std max absolute error | Overall maximum | Relative Frobenius mean | Median | Std | Min | Max |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Perfect CSI | 0.00113150565356 | 0.000145238084865 | 0.00174943555737 | 0.000279983324363 | 0.000268695285329 | 7.48234569632e-05 | 0.00012006348038 | 0.000684483442583 |
| Estimated CSI | 0.00113898072674 | 0.000156027126862 | 0.00219558813882 | 0.00027884061556 | 0.00026742666055 | 7.42607214129e-05 | 0.000113150869625 | 0.000636142734629 |

Relative Frobenius error is NaN when reference Frobenius norm <= 1e-12. FPGA versus double includes Q4.12 quantization and arithmetic; the RTL-matched exact check is separate. The aggregate heatmap averages absolute element-wise errors over all tested matrices and both CSI modes.

## Beamforming and communication

Alignment is phase invariant: `abs(w_ref'*w_fpga)`. The CSV includes normalized dominant eigenvalue gaps and flags gaps below 1e-06 as ill-conditioned; those alignments should not be treated as ordinary hardware failures. Gain uses actual H for both CSI categories; zero/near-zero gains yield NaN dB. All four BER/EVM paths share H, Hhat, bits, symbols, noise, pilot SNR and data Eb/N0. Zero BER points remain 0/N in CSV and are omitted from the logarithmic plot.

- Perfect CSI beamformer alignment: mean 0.999999978348, median 0.999999990088, std 4.59648370576e-08, min 0.999999152636, max 0.999999999584; maximum alignment error 8.4736431627e-07.
- Estimated CSI beamformer alignment: mean 0.999999980493, median 0.999999990362, std 3.83036136215e-08, min 0.999999463845, max 0.999999999798; maximum alignment error 5.36155484121e-07.
- Perfect CSI gain difference dB: mean -8.80604496355e-08, median -6.04733090237e-08, std 9.04442520553e-08, min -1.03464386648e-06, max -3.44101355758e-09.
- Estimated CSI gain difference dB: mean 1.45080031711e-06, median -3.02895927055e-07, std 5.16387618111e-05, min -0.000298356306266, max 0.000493533317576.
- Perfect CSI BER differences across Eb/N0: mean 0, median 0, std 0, min 0, max 0; EVM differences (percentage points): mean 9.27420278605e-07, median 3.84193640457e-07, std 1.58062983306e-06, min -8.12535663641e-07, max 3.1570154384e-06.
- Estimated CSI BER differences across Eb/N0: mean -1.42857142857e-07, median 0, std 2.43975018237e-07, min -5e-07, max 0; EVM differences (percentage points): mean -0.000273136730805, median -0.000149665045507, std 0.000375679226101, min -0.00084769178385, max 0.000114891540083.
| Eb/N0 | Path | Errors/Bits | BER | EVM (%) | BER diff vs MATLAB | EVM diff (pp) |
|---:|---|---:|---:|---:|---:|---:|
| 0 | MATLAB reference + perfect CSI | 124/2000000 | 6.2e-05 | 23.4142805298 | 0 | 0 |
| 0 | FPGA + perfect CSI | 124/2000000 | 6.2e-05 | 23.4142836692 | 0 | 3.13945993469e-06 |
| 0 | MATLAB reference + estimated CSI | 139/2000000 | 6.95e-05 | 23.5267988566 | 0 | 0 |
| 0 | FPGA + estimated CSI | 138/2000000 | 6.9e-05 | 23.5259511648 | -5e-07 | -0.00084769178385 |
| 2 | MATLAB reference + perfect CSI | 2/2000000 | 1e-06 | 18.6034741112 | 0 | 0 |
| 2 | FPGA + perfect CSI | 2/2000000 | 1e-06 | 18.6034732986 | 0 | -8.12535663641e-07 |
| 2 | MATLAB reference + estimated CSI | 5/2000000 | 2.5e-06 | 18.816232402 | 0 | 0 |
| 2 | FPGA + estimated CSI | 4/2000000 | 2e-06 | 18.8163472935 | -5e-07 | 0.000114891540083 |
| 4 | MATLAB reference + perfect CSI | 0/2000000 | 0 | 14.7630082935 | 0 | 0 |
| 4 | FPGA + perfect CSI | 0/2000000 | 0 | 14.7630086777 | 0 | 3.84193640457e-07 |
| 4 | MATLAB reference + estimated CSI | 0/2000000 | 0 | 15.0726044802 | 0 | 0 |
| 4 | FPGA + estimated CSI | 0/2000000 | 0 | 15.072052525 | 0 | -0.000551955228628 |
| 6 | MATLAB reference + perfect CSI | 0/2000000 | 0 | 11.7360608564 | 0 | 0 |
| 6 | FPGA + perfect CSI | 0/2000000 | 0 | 11.7360610516 | 0 | 1.95196653507e-07 |
| 6 | MATLAB reference + estimated CSI | 0/2000000 | 0 | 12.1562723926 | 0 | 0 |
| 6 | FPGA + estimated CSI | 0/2000000 | 0 | 12.1562952323 | 0 | 2.28396724378e-05 |
| 8 | MATLAB reference + perfect CSI | 0/2000000 | 0 | 9.32266673931 | 0 | 0 |
| 8 | FPGA + perfect CSI | 0/2000000 | 0 | 9.32266989633 | 0 | 3.1570154384e-06 |
| 8 | MATLAB reference + estimated CSI | 0/2000000 | 0 | 9.87166731225 | 0 | 0 |
| 8 | FPGA + estimated CSI | 0/2000000 | 0 | 9.87111340589 | 0 | -0.000553906358435 |
| 10 | MATLAB reference + perfect CSI | 0/2000000 | 0 | 7.4071253948 | 0 | 0 |
| 10 | FPGA + perfect CSI | 0/2000000 | 0 | 7.40712525529 | 0 | -1.39510840214e-07 |
| 10 | MATLAB reference + estimated CSI | 0/2000000 | 0 | 8.10147771551 | 0 | 0 |
| 10 | FPGA + estimated CSI | 0/2000000 | 0 | 8.10153124559 | 0 | 5.35300882625e-05 |
| 12 | MATLAB reference + perfect CSI | 0/2000000 | 0 | 5.88369396405 | 0 | 0 |
| 12 | FPGA + perfect CSI | 0/2000000 | 0 | 5.88369453217 | 0 | 5.68122787037e-07 |
| 12 | MATLAB reference + estimated CSI | 0/2000000 | 0 | 6.75746449317 | 0 | 0 |
| 12 | FPGA + estimated CSI | 0/2000000 | 0 | 6.75731482813 | 0 | -0.000149665045507 |

RTL-matched Q4.12 reference: maximum absolute error 0 (must be exactly zero for the run to continue). This check measures RTL agreement separately from the FPGA-versus-double quantization/arithmetic error above. Transaction/protocol and RTL validation: PASS for all 2000 requests. FPGA computes Gram matrices only; MATLAB computes beamformers. The full communication chain is not claimed bit-accurate.

## Result status

| Result | Status |
|---|---|
| Maximum absolute matrix error, perfect and estimated CSI | PASS — computed for all realizations |
| Relative Frobenius error and summary statistics | PASS — computed; near-zero references are NaN |
| Representative and aggregate error heatmaps | PASS — generated |
| Multi-realization physical FPGA accuracy | PASS — 1000 matrices, 2000 physical transactions |
| Phase-invariant beamformer alignment and eigenvalue-gap flags | PASS — computed for both CSI modes |
| Actual-channel beamforming gain comparison | PASS — computed for both CSI modes |
| Paired BER/EVM comparison across configured Eb/N0 | PASS — measured for all four CSI/source paths |

The statuses mean the measurements/artifacts completed successfully; no arbitrary pass threshold is imposed on numerical error.
