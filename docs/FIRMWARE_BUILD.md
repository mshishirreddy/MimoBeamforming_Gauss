# Recreate the Zynq firmware

Use Vitis 2022.1. The checked-in XSA files provide the hardware handoffs; platform metadata, BSP sources, and application build output are generated locally.

## Create a platform and application

For each design:

1. In Vitis, create a platform project from the matching XSA listed below. Select processor `ps7_cortexa9_0` and operating system `standalone`.
2. Build or generate the platform so Vitis creates the hardware specification and standalone BSP, including the custom accelerator driver.
3. Create an application project using that platform and a standalone domain. Select an empty application template (or the normal C application template).
4. Import the matching firmware source and header files into the application. Keep the selected `main.c` as the only application entry point.
5. Build the application. Vitis generates the BSP and compiler output in its workspace; these generated files are not stored in this repository.
6. Program the bitstream exported with the same hardware design, then download the resulting ELF to the Zynq PS. Connect the board UART before running the MATLAB HIL client.

| Design | Hardware handoff | Firmware sources | Entry point |
|---|---|---|---|
| Gauss | `firmware/gauss_platform/gauss_accelerator.xsa` | `firmware/gauss_uart_server/src/` | `main.c` |
| Conventional | `firmware/conventional_platform/conventional_timing_fixed_20261029.xsa` | `firmware/conventional_uart_server/src/` | `main.c` |

For the Gauss application, `variants/main_physical_test_passed.c` is an alternate entry point. Do not include it together with `src/main.c`, since both define `main()`.

The source workspaces' Vitis `.prj` and platform Tcl descriptors were not copied because they embed stale workspace paths. The XSA handoffs were used to generate both standalone platforms with Vitis/XSCT 2022.1 during repository review. The application source import and board download still need to be performed in the user's Vitis workspace and on the physical board.

## XSCT platform generation

The same platform generation can be performed from XSCT 2022.1. Replace `<platform>` and `<design>.xsa` with a fresh output name and one of the handoffs above:

```tcl
platform create -name <platform> -hw <design>.xsa -proc ps7_cortexa9_0 -os standalone -out <output-directory>
platform write
platform generate
```

Run this from an XSCT 2022.1 prompt. Create a separate platform per XSA; do not use a Gauss platform with the conventional firmware or bitstream.

After the firmware is built and downloaded, run the MATLAB HIL command in the README with the host's assigned serial port. HIL validation is a separate physical-board step; platform generation alone does not demonstrate a hardware run.
