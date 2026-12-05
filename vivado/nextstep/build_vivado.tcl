set script_dir [file dirname [file normalize [info script]]]
set project_file [file join $script_dir nextstep.xpr]
set repo_root [file normalize [file join $script_dir .. ..]]
set output_dir [file join $repo_root build gauss]
file mkdir $output_dir

open_project $project_file
report_ip_status -file [file join $output_dir ip_status.rpt]
reset_run impl_1
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
set synth_status [get_property STATUS [get_runs synth_1]]
puts "SYNTH_STATUS=$synth_status"
if {![string match -nocase *complete* $synth_status]} { error "Synthesis did not complete: $synth_status" }
open_run synth_1
report_utilization -file [file join $output_dir synthesis_utilization.rpt]
report_timing_summary -file [file join $output_dir synthesis_timing.rpt]
close_design
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
set impl_status [get_property STATUS [get_runs impl_1]]
puts "IMPLEMENTATION_STATUS=$impl_status"
if {![string match -nocase *complete* $impl_status]} { error "Implementation did not complete: $impl_status" }
open_run impl_1
report_utilization -file [file join $output_dir implementation_utilization.rpt]
report_timing_summary -file [file join $output_dir implementation_timing.rpt]
write_hw_platform -fixed -include_bit -force -file [file join $output_dir gauss_accelerator.xsa]
close_design
close_project
exit
