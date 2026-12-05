open_project C:/FPGA/Minipro/nextstep/nextstep.xpr
set bd [get_files C:/FPGA/Minipro/nextstep/nextstep.srcs/sources_1/bd/gauss_accelerator_bd/gauss_accelerator_bd.bd]
reset_target all $bd
generate_target all $bd
export_ip_user_files -of_objects $bd -no_script -sync -force -quiet
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
save_project
close_project
exit
