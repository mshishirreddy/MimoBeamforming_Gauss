open_project C:/FPGA/Minipro/nextstep/nextstep.xpr
report_ip_status -file C:/FPGA/Minipro/nextstep/ip_status_after_refresh.rpt
reset_run impl_1
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
set synth_status [get_property STATUS [get_runs synth_1]]
puts "SYNTH_STATUS=$synth_status"
if {![string match -nocase *complete* $synth_status]} { error "Synthesis did not complete: $synth_status" }
open_run synth_1
report_utilization -file C:/FPGA/Minipro/nextstep/synthesis_utilization.rpt
report_timing_summary -file C:/FPGA/Minipro/nextstep/synthesis_timing.rpt
close_design
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
set impl_status [get_property STATUS [get_runs impl_1]]
puts "IMPLEMENTATION_STATUS=$impl_status"
if {![string match -nocase *complete* $impl_status]} { error "Implementation did not complete: $impl_status" }
open_run impl_1
report_utilization -file C:/FPGA/Minipro/nextstep/implementation_utilization.rpt
report_timing_summary -file C:/FPGA/Minipro/nextstep/implementation_timing.rpt
write_hw_platform -fixed -include_bit -force -file C:/FPGA/Minipro/nextstep/gauss_accelerator_updated.xsa
close_design
close_project
exit
