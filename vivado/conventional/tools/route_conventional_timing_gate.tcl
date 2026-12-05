set pr {C:/FPGA/Minipro/conventional_hil/nextstep}
set out {C:/FPGA/Minipro/conventional_hil/reports}
open_project $pr/nextstep.xpr
reset_run impl_1
set_property GEN_FULL_BITSTREAM 0 [get_runs impl_1]
launch_runs impl_1 -to_step route_design -jobs 4
wait_on_run impl_1
set s [get_property STATUS [get_runs impl_1]]
puts "CONVENTIONAL_ROUTE_STATUS=$s"
if {![string match -nocase *route_design* $s]} {error "Routing failed: $s"}
open_run impl_1
report_utilization -file $out/conventional_implementation_utilization.rpt
report_utilization -hierarchical -file $out/conventional_implementation_utilization_hierarchical.rpt
report_timing_summary -file $out/conventional_implementation_timing.rpt
report_timing -max_paths 20 -report_unconstrained -file $out/conventional_critical_paths.rpt
report_drc -file $out/conventional_drc.rpt
report_methodology -file $out/conventional_methodology.rpt
report_io -file $out/conventional_io.rpt
report_clock_utilization -file $out/conventional_clock_utilization.rpt
report_route_status -file $out/conventional_route_status.rpt
report_power -file $out/conventional_power.rpt
close_design
close_project
exit
