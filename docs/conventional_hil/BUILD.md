# Conventional firmware build notes

The original Vitis application descriptors refer to generated platform paths outside this repository. The conventional C sources and the corresponding hardware handoff are retained here.

1. In Vitis 2022.1, create a platform project from firmware/conventional_platform/conventional_timing_fixed_20261029.xsa.
2. Create a standalone Cortex-A9 application and import the C and header files from firmware/conventional_uart_server/src/.
3. Allow Vitis to generate the BSP for that platform, then build the application.
4. Program the matching conventional bitstream and firmware before using the conventional MATLAB UART client.

The MATLAB protocol test and latest saved HIL evidence are retained under matlab/conventional_hil/ and results/hil/conventional/.
