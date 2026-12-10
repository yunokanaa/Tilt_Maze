set root [file dirname [file normalize [info script]]]

create_project tilt_maze $root/vivado -part xc7a100tcsg324-1 -force
catch { set_property board_part digilentinc.com:nexys-a7-100t:part0:1.2 [current_project] }
set_property target_language Verilog [current_project]

add_files -norecurse [glob $root/design/*.v]
set_property top top [get_filesets sources_1]

add_files -fileset constrs_1 -norecurse $root/constraints/nexys_a7_tilt_maze.xdc

add_files -fileset sim_1 -norecurse [glob $root/sim/*.v]
set_property top tb_clk_enable [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {-all} -objects [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "Tilt Maze project ready: top = top, [llength [get_files -of_objects [get_filesets sources_1]]] design files"
