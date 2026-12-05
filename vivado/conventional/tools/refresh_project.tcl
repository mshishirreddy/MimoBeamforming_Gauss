set proj_root {C:/FPGA/Minipro/conventional_hil/nextstep}
set repo {C:/FPGA/Minipro/conventional_hil/ip_repo/gauss_accelerator_axi_lite_1.0}
open_project $proj_root/nextstep.xpr
set_property ip_repo_paths [list $repo] [current_project]
update_ip_catalog -rebuild
set bdfile [get_files -all */gauss_accelerator_bd.bd]
if {[llength $bdfile] != 1} {error "Expected one block design, found $bdfile"}
open_bd_design $bdfile
validate_bd_design -force
save_bd_design
generate_target all $bdfile
update_compile_order -fileset sources_1
report_ip_status -file C:/FPGA/Minipro/conventional_hil/ip_status.rpt
close_project
exit
