set proj_root {C:/FPGA/Minipro/conventional_hil/nextstep}
set repo {C:/FPGA/Minipro/conventional_hil/ip_repo/gauss_accelerator_axi_lite_1.0}
open_project $proj_root/nextstep.xpr
set_property ip_repo_paths [list $repo] [current_project]
update_ip_catalog -rebuild
set ips [get_ips -all *gauss_accelerator_bd_gauss_accelerator_ax_0_0*]
if {[llength $ips] != 1} {error "Expected one custom IP, found $ips"}
report_ip_status -file C:/FPGA/Minipro/conventional_hil/ip_status_before_rev8_upgrade.rpt
upgrade_ip $ips
set bd [get_files -all */gauss_accelerator_bd.bd]
if {[llength $bd] != 1} {error "Expected one block design, found $bd"}
open_bd_design $bd
reset_target all $bd
validate_bd_design -force
save_bd_design
generate_target all $bd
update_compile_order -fileset sources_1
report_ip_status -file C:/FPGA/Minipro/conventional_hil/ip_status_after_rev8_upgrade.rpt
close_project
exit
