open_project {C:/FPGA/Minipro/conventional_hil/nextstep/nextstep.xpr}
open_run synth_1
opt_design
place_design
phys_opt_design
route_design
report_utilization -file {C:/FPGA/Minipro/conventional_hil/reports/conventional_implementation_utilization.rpt}
report_utilization -hierarchical -file {C:/FPGA/Minipro/conventional_hil/reports/conventional_implementation_utilization_hierarchical.rpt}
report_timing_summary -file {C:/FPGA/Minipro/conventional_hil/reports/conventional_implementation_timing.rpt}
report_timing -max_paths 20 -file {C:/FPGA/Minipro/conventional_hil/reports/conventional_critical_paths.rpt}
report_drc -file {C:/FPGA/Minipro/conventional_hil/reports/conventional_drc.rpt}
report_methodology -file {C:/FPGA/Minipro/conventional_hil/reports/conventional_methodology.rpt}
report_io -file {C:/FPGA/Minipro/conventional_hil/reports/conventional_io.rpt}
report_clock_utilization -file {C:/FPGA/Minipro/conventional_hil/reports/conventional_clock_utilization.rpt}
report_route_status -file {C:/FPGA/Minipro/conventional_hil/reports/conventional_route_status.rpt}
report_power -file {C:/FPGA/Minipro/conventional_hil/reports/conventional_power.rpt}
write_checkpoint -force {C:/FPGA/Minipro/conventional_hil/reports/conventional_routed_no_bit.dcp}
close_design
close_project
exit
