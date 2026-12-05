open_project {C:/FPGA/Minipro/conventional_hil/nextstep/nextstep.xpr}
set rr [get_runs impl_1]
puts "RUNPROPS=[list_property $rr]"
foreach p [list_property $rr] { if {[string match *WRITE_BITSTREAM* $p] || [string match *BITSTREAM* $p]} {puts "$p=[get_property $p $rr]"} }
close_project
exit
