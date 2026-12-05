open_project C:/FPGA/Minipro/nextstep/nextstep.xpr
set core [ipx::open_core C:/FPGA/Minipro/ip_repo/gauss_accelerator_axi_lite_1.0/component.xml]
set_property core_revision 6 $core
ipx::update_checksums $core
ipx::save_core $core
update_ip_catalog -rebuild -repo_path C:/FPGA/Minipro/ip_repo/gauss_accelerator_axi_lite_1.0
set ip [get_ips gauss_accelerator_bd_gauss_accelerator_ax_0_0]
report_ip_status
upgrade_ip $ip
reset_target all $ip
generate_target all $ip
set bd [get_files C:/FPGA/Minipro/nextstep/nextstep.srcs/sources_1/bd/gauss_accelerator_bd/gauss_accelerator_bd.bd]
generate_target all $bd
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
save_project
close_project
exit

