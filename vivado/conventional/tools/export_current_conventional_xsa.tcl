# Export an XSA from the timing-fixed routed checkpoint, not the stale impl_1
# run or the October 18 XSA files. All inputs and outputs are inside this
# conventional project.
set root "C:/FPGA/Minipro/conventional_hil"
set project "$root/nextstep/nextstep.xpr"
set routed_dcp "$root/reports/conventional_routed_no_bit.dcp"
set output_xsa "$root/hardware/conventional_timing_fixed_20261029.xsa"

if {![file exists $project]} { error "Vivado project not found: $project" }
if {![file exists $routed_dcp]} { error "Routed checkpoint not found: $routed_dcp" }
if {[file exists $output_xsa]} { error "Refusing to overwrite existing XSA: $output_xsa" }

open_project $project
if {[llength [get_designs -quiet]] > 0} { close_design }
open_checkpoint $routed_dcp
puts "Export design: [current_design]"
puts "Export part: [get_property PART [current_design]]"
report_property [current_design]
write_hw_platform -fixed -include_bit -force -file $output_xsa
close_design
close_project
puts "CURRENT_CONVENTIONAL_XSA=$output_xsa"
exit
