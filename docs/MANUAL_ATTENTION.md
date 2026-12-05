# Manual attention

- The Vivado project files contain project-location metadata from the original workspace. HDL, BD, XCI, constraints, and IP references are project-relative; open the .xpr from this checkout and save it if Vivado asks to update its location.
- Vitis .prj and platform .tcl files in the source workspaces contained absolute paths and conflicting generated-platform references, so the repository keeps the firmware C sources and hardware handoff XSA files rather than those stale workspace descriptors. Create fresh Vitis platforms and applications from the included XSA files.
- The MATLAB HIL scripts default to COM8; pass the host's actual serial port in the options when needed. The separate timing runner also expects XSCT/JTAG access.
- Vivado and Vitis generated wrappers, output products, BSPs, caches, and implementation runs are omitted and must be regenerated with the stated tool versions.
- Vivado 2022.1 opens both XPRs and loads each local custom IP repository. On the review machine, the ZedBoard part definition `avnet.com:zedboard:part0:1.4` is missing. Vivado therefore reports the Processing System and Processor System Reset IP as `IP board change`/locked, and `validate_bd_design` cannot complete. Install/register the matching ZedBoard board files, then review and retarget those IPs in the checkout before regenerating outputs. The XSA handoffs independently generate standalone platforms in Vitis/XSCT 2022.1.
- Run Vivado batch commands with the repository checkout (or a temporary directory) as the process working directory. Opening the block design can emit a `NA/ps7_summary.html` file relative to the process working directory.
- Existing Gauss and conventional reports are from different design snapshots/dates. Do not present their numbers as a controlled same-revision experiment.
- The legacy standalone run_full_flow.m was excluded because it points to a machine-specific temporary Vivado simulation directory unrelated to the current project. Its associated original files remain in C:\FPGA\Minipro; no source was removed there.


Additional Vivado support Tcl/Python utilities are preserved under vivado/conventional/tools and some historical project scripts still contain the former local workspace path. The documented portable Gauss build script has been rebased; inspect and update a legacy support script before running it from another checkout.
