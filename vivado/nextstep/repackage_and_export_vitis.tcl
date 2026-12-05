open_project C:/FPGA/Minipro/nextstep/nextstep.xpr
set core [ipx::open_core C:/FPGA/Minipro/ip_repo/gauss_accelerator_axi_lite_1.0/component.xml]
set_property core_revision 6 $core
ipx::update_checksums $core
ipx::save_core $core
update_ip_catalog -rebuild -repo_path C:/FPGA/Minipro/ip_repo/gauss_accelerator_axi_lite_1.0
set ip [get_ips gauss_accelerator_bd_gauss_accelerator_ax_0_0]
upgrade_ip $ip
set bd [get_files C:/FPGA/Minipro/nextstep/nextstep.srcs/sources_1/bd/gauss_accelerator_bd/gauss_accelerator_bd.bd]
reset_target all $bd
generate_target all $bd
export_ip_user_files -of_objects $bd -no_script -sync -force -quiet
open_run impl_1
write_hw_platform -fixed -include_bit -force -file C:/FPGA/Minipro/nextstep/gauss_accelerator_updated.xsa
close_design
save_project
close_project
exit
