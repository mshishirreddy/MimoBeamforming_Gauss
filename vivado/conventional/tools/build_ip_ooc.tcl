set pr {C:/FPGA/Minipro/conventional_hil/nextstep}
open_project $pr/nextstep.xpr
set r [get_runs gauss_accelerator_bd_gauss_accelerator_ax_0_0_synth_1]
reset_run $r
launch_runs $r -jobs 4
wait_on_run $r
set s [get_property STATUS $r]
puts "CUSTOM_IP_SYNTH_STATUS=$s"
if {![string match -nocase *complete* $s]} {error "Custom IP synthesis failed: $s"}
close_project
exit
