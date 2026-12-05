set old {C:/FPGA/Minipro/conventional_hil/backup_before_timing_fix_20261028/nextstep/nextstep.runs/gauss_accelerator_bd_gauss_accelerator_ax_0_0_synth_1/gauss_accelerator_bd_gauss_accelerator_ax_0_0.dcp}
set cur {C:/FPGA/Minipro/conventional_hil/nextstep/nextstep.runs/gauss_accelerator_bd_gauss_accelerator_ax_0_0_synth_1/gauss_accelerator_bd_gauss_accelerator_ax_0_0.dcp}
foreach dcp [list $old $cur] {
  open_checkpoint $dcp
  set fd [get_cells -hier -filter {REF_NAME == FDRE}]
  set dsp [get_cells -hier -filter {REF_NAME == DSP48E1}]
  set term [get_cells -hier -regexp {.*term.*}]
  puts "DCP=$dcp FDRE=[llength $fd] DSP48=[llength $dsp] TERM=[llength $term]"
  puts "TERM_NAMES=[lrange $term 0 12]"
  if {[llength $dsp]>0} {puts "DSP_SAMPLE=[report_property -return_string [lindex $dsp 0]]"}
  close_design
}
exit
