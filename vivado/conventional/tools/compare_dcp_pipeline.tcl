set ooc {C:/FPGA/Minipro/conventional_hil/nextstep/nextstep.runs/gauss_accelerator_bd_gauss_accelerator_ax_0_0_synth_1/gauss_accelerator_bd_gauss_accelerator_ax_0_0.dcp}
set route {C:/FPGA/Minipro/conventional_hil/nextstep/nextstep.runs/impl_1/gauss_accelerator_bd_wrapper_routed.dcp}
open_checkpoint $ooc
puts "OOC term-valid cells=[llength [get_cells -hier -filter {NAME =~ *term_valid_reg*}]]; term data regs=[llength [get_cells -hier -filter {NAME =~ *real_term_reg* || NAME =~ *imag_term_reg*}]]"
close_design
open_checkpoint $route
puts "ROUTED term-valid cells=[llength [get_cells -hier -filter {NAME =~ *term_valid_reg*}]]; term data regs=[llength [get_cells -hier -filter {NAME =~ *real_term_reg* || NAME =~ *imag_term_reg*}]]"
puts "ROUTED accum cells=[llength [get_cells -hier -filter {NAME =~ *PE00*acc_imag_out_reg*}]]"
report_utilization -file C:/FPGA/Minipro/conventional_hil/reports/route_checkpoint_utilization.rpt
close_design
exit
