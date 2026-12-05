open_project {C:/FPGA/Minipro/conventional_hil/nextstep/nextstep.xpr}
foreach f [get_files -all *complex_processing_element_conventional_fixed.v] {puts "PEFILE=$f"; report_property $f}
foreach f [get_files -all *complex_systolic_array_4x4_conventional_scheduled.v] {puts "SCHEDFILE=$f"; report_property $f}
foreach ip [get_ips -all] {if {[string match *gauss_accelerator_bd_gauss_accelerator_ax_0_0* $ip]} {puts "IP=$ip"; report_property $ip}}
close_project
exit
