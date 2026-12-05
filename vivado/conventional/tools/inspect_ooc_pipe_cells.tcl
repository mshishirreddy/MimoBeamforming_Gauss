open_checkpoint {C:/FPGA/Minipro/conventional_hil/nextstep/nextstep.runs/gauss_accelerator_bd_gauss_accelerator_ax_0_0_synth_1/gauss_accelerator_bd_gauss_accelerator_ax_0_0.dcp}
foreach pe {PE00 PE01 PE10 PE33} {
  set regs [get_cells -hier -filter "NAME =~ *$pe* && REF_NAME == FDRE"]
  puts "$pe FDRE_COUNT=[llength $regs] NAMES=[lrange $regs 0 20]"
}
puts "TERM_NETS=[get_nets -hier -regexp {.*(real|imag)_term.*}]"
puts "SCALED_NETS=[get_nets -hier -regexp {.*(real|imag)_scaled.*}]"
puts "PRODUCT_REG_CELLS=[get_cells -hier -regexp {.*(real|imag).*reg.*}]"
close_design
exit
