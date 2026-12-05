open_project {C:/FPGA/Minipro/conventional_hil/nextstep/nextstep.xpr}
puts "RUNS=[get_runs]"
foreach f [get_files -all *complex_processing_element_conventional_fixed.v] {puts "F=$f"; puts "NEEDS_REFRESH=[get_property NEEDS_REFRESH $f]"; puts "PARENT=[get_property PARENT_COMPOSITE_FILE $f]"}
set ip [get_ips -all *gauss_accelerator_bd_gauss_accelerator_ax_0_0*]
puts "IP=$ip"
report_property $ip
close_project
exit

