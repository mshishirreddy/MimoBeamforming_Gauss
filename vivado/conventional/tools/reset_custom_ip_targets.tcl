open_project {C:/FPGA/Minipro/conventional_hil/nextstep/nextstep.xpr}
set ips [get_ips -all *gauss_accelerator_bd_gauss_accelerator_ax_0_0*]
if {[llength $ips] != 1} {error "Expected one custom IP, found $ips"}
reset_target all $ips
generate_target all $ips
update_compile_order -fileset sources_1
close_project
exit
