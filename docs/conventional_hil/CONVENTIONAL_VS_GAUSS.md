# Routed conventional vs. Gauss implementation comparison

Comparison uses the latest available implementation reports for each isolated design. Gauss report and bitstream evidence were inspected read-only. Both reports target the Zynq-7000 `xc7z020clg484-1` and a 10.000 ns (100 MHz) clock. Timing, DRC, methodology, and route status are from routed reports. Resource counts use the latest utilization report in each implementation run; for Gauss the saved utilization report is the post-placement report, and no separate post-route utilization report was present.

## Implementation results

| Metric | Gauss | Conventional timing-fixed | Conventional minus Gauss |
| --- | ---: | ---: | ---: |
| Slice LUTs | 4,805 | 3,240 | −1,565 (−32.57%) |
| Slice registers | 7,752 | 4,763 | −2,989 (−38.56%) |
| DSP blocks | 48 | 64 | +16 (+33.33%) |
| BRAM tiles | 0 | 0 | 0 |
| Clock target | 10.000 ns | 10.000 ns | unchanged |
| Routed WNS | +0.491 ns | +0.386 ns | −0.105 ns |
| Routed WHS | +0.013 ns | +0.032 ns | +0.019 ns |
| Setup failing endpoints | 0 | 0 | 0 |
| Hold failing endpoints | 0 | 0 | 0 |
| DRC errors | 0 | 0 | 0 |
| DRC warnings | 84 | 30 | −54 |
| Methodology violations | 0 | 0 | 0 |
| DSP pipelining warnings | 84 | 30 | −54 |

The reported conventional DSP warnings are 8 `DPIP-1` input-pipeline advisories and 22 `DPOP-2` MREG-output-pipeline advisories. They describe DSP register stages that are not used. The design retains its explicit product-term register before accumulation; the routed 10 ns timing check passes with 0.386 ns setup margin and 0.032 ns hold margin. The advisories were reviewed and left unchanged because the routed design meets timing and no functional or DRC error is reported. Gauss reports 36 `DPIP-1` and 48 `DPOP-2` warnings.

The current conventional worst setup path is `feed_k_reg[1]` to `PE00/imag_raw/PCIN[0]`: 8.096 ns data delay, split into 4.555 ns logic and 3.541 ns routing, with three logic levels (`DSP48E1=1`, `LUT6=2`) and +0.386 ns slack. This is a feed/control-to-DSP cascade input path. The prior failing product-to-accumulator path was addressed by registering the recombined, Q4.12-scaled term before the accumulator; the 40-bit accumulator architecture was preserved.

## Datapath and scheduling

| Property | Gauss | Conventional timing-fixed |
| --- | --- | --- |
| Complex multiply mapping | Three 16×16 products per PE using Gauss recombination | Four 16×16 products per PE (`ac`, `bd`, `ad`, `bc`) |
| DSP count | 48 | 64 |
| Product arithmetic | Signed Q4.12, arithmetic shift by 12, signed 40-bit accumulation | Signed Q4.12, arithmetic shift by 12, signed 40-bit accumulation |
| PE pipeline | Product registers, complex recombination/scaling registers, accumulator stage: three stages | Operand/valid hop is one cycle; scaled product term register then accumulation: two-edge product-to-accumulator latency |
| Initiation interval | One valid term per cycle per PE | One valid term per cycle per PE |
| Spatial valid skew | Three cycles per systolic hop; array feed skew is `3*(row+column)` | One cycle per systolic hop; four feed cycles, then eight drain cycles |
| Controller reset/feed/drain schedule | Full-controller feed/drain cycle count not established from the available routed source/report set | Two reset cycles, four feed cycles, eight drain cycles, then result store |

Both implementations preserve the 4×4 complex product and Q4.12 truncation semantics. The conventional schedule was changed with the added product register so valid data drains through the six-hop farthest PE and is accumulated exactly once.

## Bitstreams and provenance

| Design | Bitstream | Size | Modification time | SHA-256 |
| --- | --- | ---: | --- | --- |
| Gauss | `<repository-root>\nextstep\nextstep.runs\impl_1\gauss_accelerator_bd_wrapper.bit` | 4,045,688 bytes | 2026-10-18 18:11:01 | `795D9EEF310B94982D4353FD6A01C4401CDB60C4A09A4DACBFBC022073C6C973` |
| Conventional | `<repository-root>\conventional_hil\bitstream\conventional_accelerator_timing_fixed.bit` | 4,045,688 bytes | 2026-10-28 22:28:54 | `363B87065EA5D4FCCFC748FF40867A15E07D54E4E78A2C834EE0EEDD6FEA5E4F` |

The conventional bitstream was written successfully from the routed conventional checkpoint `reports/conventional_routed_no_bit.dcp`; the Vivado 2022.1 bit-generation log records successful completion with zero errors. The current conventional RTL, constraints, project, reports, checkpoint, and bitstream are recorded in `reports/offline_readiness_source_hashes.sha256`.

The Gauss report/bit pair is the latest available routed run in `nextstep.runs/impl_1`. No historical Gauss source-hash manifest ties the 2026-10-18 bitstream cryptographically to the current source files; current read-only Gauss RTL and artifact hashes are recorded in the conventional project's readiness manifest as comparison evidence. No source-to-bit identity claim beyond the available run reports is made.

## Report evidence

- Conventional: `reports/conventional_implementation_utilization.rpt`, `reports/conventional_implementation_timing.rpt`, `reports/conventional_critical_paths.rpt`, `reports/conventional_drc.rpt`, `reports/conventional_methodology.rpt`, `reports/conventional_route_status.rpt`, and `reports/conventional_io.rpt`.
- Gauss: `<repository-root>\nextstep\nextstep.runs\impl_1` routed utilization, timing summary, DRC, methodology, and route-status reports.
- Both designs have 0 setup/hold failures, 0 DRC errors, and 0 methodology violations in the reports used here. Conventional has 30 advisory DSP warnings; Gauss has 84.

