# Gauss-Based 4×4 MIMO Beamforming Accelerator


This repository contains the RTL, Vivado projects, Zynq firmware sources, MATLAB models, and selected measured artifacts for a 4×4 complex systolic matrix multiplier used in MIMO beamforming.

## Problem and objective

The beamformer forms 4×4 Gram matrices such as H'*H and Hhat'*Hhat. Their dominant eigenvectors determine transmit beamforming weights. This project accelerates the matrix products with a 4×4 systolic array on a Zynq-7000 ZedBoard and validates them from MATLAB and through a UART hardware-in-the-loop (HIL) path.

The fixed-point RTL uses signed 16-bit Q4.12 real and imaginary components and 40-bit accumulators. A custom AXI4-Lite IP wrapper exposes the accelerator to the Zynq processing system.

## Gauss complex multiplication

For (a + j b)(c + j d), the Gauss form uses three real multiplications:

    p1 = a*c
    p2 = b*d
    p3 = (a+b)*(c+d)
    real = p1 - p2
    imag = p3 - p1 - p2

The conventional form uses four real multiplications (ac, bd, ad, and bc). For 16 complex processing elements, that is 48 versus 64 real multipliers, a 25% reduction in multiplier count. The saved Vivado reports also show 48 versus 64 DSP48s for their respective whole designs; see the comparison caveat below.

## Architecture

    MATLAB MIMO model and HIL client
                  | UART, binary GM4X/GR4X protocol
                  v
    Zynq-7000 processing system and firmware
                  | AXI4-Lite
                  v
    Gauss accelerator IP
                  |
                  v
    4×4 complex systolic array
                  |
                  v
    Q4.12 complex matrix product

The MATLAB model generates channels and pilots, calculates H'*H / Hhat'*Hhat, and uses the returned Gram matrices for beamformer selection. The FPGA computes the matrix products; MATLAB performs the remaining communication simulation and metrics.

## Requirements

- Xilinx Vivado 2022.1
- Xilinx Vitis 2022.1
- MATLAB R2023a
- Zynq-7000 ZedBoard (xc7z020clg484-1) for physical HIL
- USB-UART and JTAG drivers/cable for the board
- A serial port at 115200 baud for HIL; the MATLAB scripts default to COM8, which can be changed in the options

Offline MATLAB validation does not require the board.

## Repository layout

    README.md
    .gitignore
    docs/
      conventional_hil/       Existing interface, readiness, and comparison notes
      matlab/                 MATLAB workflow and validation documentation
      RESULTS_PROVENANCE.md   Report dates, scope, and comparison limits
      MANUAL_ATTENTION.md     Known path and setup considerations
      source_file_manifest.csv
    firmware/
      gauss_uart_server/      Gauss Zynq application and timing note
      conventional_uart_server/
      gauss_platform/         Gauss hardware handoff XSA
      conventional_platform/  Conventional hardware handoff XSA
    matlab/                   MATLAB MIMO model, references, and validators
      conventional_hil/       Conventional UART/HIL host tools
      legacy_reference/       Earlier standalone fixed-point reference scripts
    results/
      vivado/gauss/            Gauss synthesis and implementation reports
      vivado/conventional/     Conventional synthesis and implementation reports
      hil/                     Selected HIL summaries and CSV evidence
    vivado/
      nextstep/                Gauss Vivado project and native source tree
      ip_repo/                 Gauss custom IP repository
      conventional/            Conventional Vivado project, IP, and scripts

The RTL, block designs, XCI files, constraints, and testbenches remain in their native Vivado project source trees. This preserves project-relative references and avoids keeping duplicate copies of the same HDL in a separate rtl/ tree.

## Open and build the Vivado projects

### Gauss design

Open vivado/nextstep/nextstep.xpr in Vivado 2022.1. The project uses its local vivado/ip_repo custom IP repository and contains the block design, XCI configuration, constraints, RTL, and testbenches.

A portable batch build script is vivado/nextstep/build_vivado.tcl. From the repository root:

    vivado -mode batch -source vivado/nextstep/build_vivado.tcl

The script runs synthesis and implementation, writes utilization and timing reports, generates the bitstream, and exports a hardware platform to build/gauss/. Vivado regenerates ignored caches, IP output products, and run directories. The saved reports in results/vivado/gauss/ are preserved evidence; rerunning the flow will create new results and may produce different values.

### Conventional design

Open vivado/conventional/nextstep/nextstep.xpr. Its custom IP repository is adjacent at vivado/conventional/ip_repo, and the project retains its own sources, block design, XCI files, constraints, and testbenches.

The scripts under vivado/conventional/tools/ include implementation, reporting, inspection, and historical source-maintenance utilities. Review a script before running it; some were created for one-off design edits. For a clean evaluation, open the project and run synthesis and implementation in Vivado 2022.1, then compare reports at matching design stages and source revisions.

## Run MATLAB validation

Start MATLAB R2023a and run:

    cd('path/to/MimoBeamforming-Gauss-repo/matlab')
    run = main('quick');       % deterministic checks; offline
    run = main('full');        % full existing validation suite
    run = main('experiment');  % offline MIMO experiment

For an explicit physical HIL run, connect and program the board with the matching firmware, close other serial-port clients, then run:

    run = main('hil', struct('serialPort','COM8'));

Use the COM port assigned by the host if it differs from COM8. main('compare') runs a fixed-budget offline/HIL comparison and requires a working board connection. run_gram_timing_comparison() is a separate timing workflow that also requires the Vitis XSCT/JTAG connection.

MATLAB runs write new output under matlab/results/; those generated packages are ignored by Git. Selected evidence from the latest saved HIL run is under results/hil/gauss/20261130_074538_hil/.

## Build firmware and run hardware

The firmware source is under firmware/gauss_uart_server/src/. Create a Vitis 2022.1 platform from firmware/gauss_platform/gauss_accelerator.xsa, then create or import a standalone Zynq application and add the source files. A fresh build through build_vivado.tcl writes its XSA to build/gauss/gauss_accelerator.xsa. The generated BSP and build products are not included; Vitis creates them from the platform. See [docs/FIRMWARE_BUILD.md](docs/FIRMWARE_BUILD.md) for step-by-step Vitis instructions and the conventional design's matching XSA.

main.c is the normal binary UART server. variants/main_physical_test_passed.c is an alternate source with its own main() and must not be compiled together with main.c. The conventional firmware source is under firmware/conventional_uart_server/src/; use firmware/conventional_platform/conventional_timing_fixed_20261029.xsa to create its Vitis platform.

Program the matching bitstream and firmware on the ZedBoard, connect its UART, and run the MATLAB HIL command above. The MATLAB client checks packet framing/CRC and validates FPGA results against the bit-accurate Q4.12 software reference.

## Resource results

The retained reports are whole-design routed results for the Zynq-7000 xc7z020clg484-1. Values below are copied from the saved Vivado reports.

| Design snapshot | Routed DSP48s | LUTs | Registers | WNS | Total on-chip power |
|---|---:|---:|---:|---:|---:|
| Gauss, 2026-10-18 | 48 | 4,805 | 7,752 | +0.491 ns | 1.835 W |
| Conventional, 2026-10-28 | 64 | 3,240 | 4,763 | +0.386 ns | 1.788 W |

The DSP count difference is 16 DSP48s (25% fewer in the Gauss report). The reports come from different project snapshots and dates, even though they target the same device and report a routed design. The conventional snapshot includes a later timing-oriented pipeline change. Treat the figures as the two recorded implementation results, not as a controlled same-revision experiment. See docs/RESULTS_PROVENANCE.md and retain the raw reports under results/vivado/.

The power report estimates are Vivado values with Medium confidence, not board power measurements. The Gauss report lists 1.690 W dynamic / 0.145 W static; the conventional report lists 1.644 W dynamic / 0.144 W static. Their different snapshots also limit direct comparison.

## HIL evidence and latency limits

The latest saved Gauss HIL summary is dated 2026-11-30 and includes 1,400 physical transactions plus BER, EVM, channel-estimation, beamforming, and transaction CSV data. The summary reports a mean end-to-end HIL transaction time of about 45.7 ms.

The firmware protocol has no FPGA cycle counter. UART transfer, firmware handling, host serial calls, and scheduling are included in HIL timing, so FPGA-only computation latency was not measured. This repository makes no claim of computational speedup. Zero observed BER errors, where present, are finite-sample observations only.

## Implemented scope and limitations

Implemented: fixed-size 4×4 Q4.12 systolic multiplication, Gauss and conventional RTL variants, AXI4-Lite integration, Zynq UART server sources, MATLAB numerical references and MIMO/HIL validation, and saved Vivado/HIL evidence.

Limitations: the hardware datapath is fixed to 4×4 matrices and Q4.12 inputs; the saved comparison reports are from different source snapshots; HIL latency does not isolate FPGA compute time; and the power values are estimates rather than board measurements. Use the README and provenance notes to distinguish implemented behavior from measurements and future evaluation work.


Future evaluation should run both RTL versions from matched source revisions and constraints, add a hardware cycle counter if FPGA-only latency is needed, and measure board power with external instrumentation.
