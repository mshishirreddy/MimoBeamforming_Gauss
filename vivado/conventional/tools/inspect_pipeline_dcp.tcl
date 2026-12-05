open_checkpoint {C:/FPGA/Minipro/conventional_hil/nextstep/nextstep.runs/gauss_accelerator_bd_gauss_accelerator_ax_0_0_synth_1/gauss_accelerator_bd_gauss_accelerator_ax_0_0.dcp}
puts "TERM_REGS=[get_cells -hier -filter {NAME =~ *real_term_reg* || NAME =~ *imag_term_reg* || NAME =~ *term_valid_reg*}]"
puts "ACC_REGS=[get_cells -hier -filter {NAME =~ *acc_real_out_reg* || NAME =~ *acc_imag_out_reg*}]"
report_utilization -file C:/FPGA/Minipro/conventional_hil/reports/ooc_pipeline_verify.rpt
close_design
exit
