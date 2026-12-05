set pr {C:/FPGA/Minipro/conventional_hil/nextstep}
open_project $pr/nextstep.xpr
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
set s [get_property STATUS [get_runs synth_1]]
puts "CONVENTIONAL_SYNTH_STATUS=$s"
if {![string match -nocase *complete* $s]} {error "Conventional top-level synthesis failed: $s"}
open_run synth_1
report_utilization -file C:/FPGA/Minipro/conventional_hil/reports/conventional_synthesis_utilization.rpt
report_utilization -hierarchical -file C:/FPGA/Minipro/conventional_hil/reports/conventional_synthesis_utilization_hierarchical.rpt
report_timing_summary -file C:/FPGA/Minipro/conventional_hil/reports/conventional_synthesis_timing.rpt
close_design
close_project
exit


