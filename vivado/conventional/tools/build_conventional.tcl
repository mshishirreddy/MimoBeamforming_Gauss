set pr {C:/FPGA/Minipro/conventional_hil/nextstep}
open_project $pr/nextstep.xpr
reset_run impl_1
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
set ss [get_property STATUS [get_runs synth_1]]
puts "CONVENTIONAL_SYNTH_STATUS=$ss"
if {![string match -nocase *complete* $ss]} {error "Conventional synthesis failed: $ss"}
open_run synth_1
report_utilization -file C:/FPGA/Minipro/conventional_hil/reports/conventional_synthesis_utilization.rpt
report_utilization -hierarchical -file C:/FPGA/Minipro/conventional_hil/reports/conventional_synthesis_utilization_hierarchical.rpt
report_timing_summary -file C:/FPGA/Minipro/conventional_hil/reports/conventional_synthesis_timing.rpt
close_design
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
set is [get_property STATUS [get_runs impl_1]]
puts "CONVENTIONAL_IMPLEMENTATION_STATUS=$is"
if {![string match -nocase *complete* $is]} {error "Conventional implementation failed: $is"}
open_run impl_1
report_utilization -file C:/FPGA/Minipro/conventional_hil/reports/conventional_implementation_utilization.rpt
report_utilization -hierarchical -file C:/FPGA/Minipro/conventional_hil/reports/conventional_implementation_utilization_hierarchical.rpt
report_timing_summary -file C:/FPGA/Minipro/conventional_hil/reports/conventional_implementation_timing.rpt
report_timing -max_paths 10 -file C:/FPGA/Minipro/conventional_hil/reports/conventional_critical_paths.rpt
report_drc -file C:/FPGA/Minipro/conventional_hil/reports/conventional_drc.rpt
report_methodology -file C:/FPGA/Minipro/conventional_hil/reports/conventional_methodology.rpt
report_io -file C:/FPGA/Minipro/conventional_hil/reports/conventional_io.rpt
report_clock_utilization -file C:/FPGA/Minipro/conventional_hil/reports/conventional_clock_utilization.rpt
close_design
close_project
exit
