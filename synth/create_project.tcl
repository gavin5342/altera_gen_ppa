# Creates the Quartus project for one build in the current directory, which is
# the build's synth/gen/ (build.sh does this). Shared by every build: it is the
# tracked source of the .qsf, and the build's own settings are in ../build.tcl.
#
# Usage: quartus_sh -t create_project.tcl <project> <design>
#   <project>  build directory name, e.g. multi_adder_5m40
#   <design>   design directory at the repository root, e.g. multi_adder
#
# ../build.tcl must set:
#   device      part number, e.g. 5M40ZM64C4
#   parameters  design parameters as a name/value list, e.g. {WIDTH 8 NUM_ADDERS 4}
# and may set:
#   power_sim_cycles  clocks in the gate-level power simulation (default: the
#                     power testbench's NUM_CYCLES); lower it for large builds
#   fit_clock_mhz     sys_clk constraint for the compile and timing closure
#                     (default 50); set it near the achievable Fmax so the
#                     Fitter optimizes for speed instead of stopping at 50 MHz
# It is sourced with the project open, so it may also make build-specific
# assignments such as set_location_assignment.
#
# Also writes fit_clock_period_ns.txt (the compile's sys_clk period, read by
# build.sh) and, for the gate-level power simulation, vsim_generics.f (the
# parameters as vsim -g options) and sim_atoms.txt (the family's Verilog
# simulation libraries in $QUARTUS_ROOTDIR/eda/sim_lib, one per line).

load_package device

lassign $quartus(args) project design
set synth_dir [file dirname [file normalize [info script]]]
set root_dir  [file dirname $synth_dir]

project_new $project -overwrite

source ../build.tcl

set family [lindex [get_part_info -family $device] 0]
set_global_assignment -name FAMILY $family
set_global_assignment -name DEVICE $device
set_global_assignment -name TOP_LEVEL_ENTITY $design
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name NUM_PARALLEL_PROCESSORS ALL

# The default drives unused pins to ground, which could fight the board while
# pin locations are unassigned.
set_global_assignment -name RESERVE_ALL_UNUSED_PINS "AS INPUT TRI-STATED"
# Quartus Prime Pro families run their pins at 1.8 V: Cyclone 10 GX supports at
# most 1.8 V outside its one 3 V bank, and Agilex 3 and Agilex 5 have 1.8-3.3 V
# only on their HVIO pins (40 on the A3CW135).
switch -- $family {
    "Cyclone 10 GX" { set io_standard "1.8 V" }
    "Agilex 3" -
    "Agilex 5"      { set io_standard "1.8-V LVCMOS" }
    default         { set io_standard "3.3-V LVCMOS" }
}
set_global_assignment -name STRATIX_DEVICE_IO_STANDARD $io_standard
# Agilex 3 reports the device-wide default but cannot place pins with it alone
# (error 179009, for any standard); it needs the standard on every pin. A
# build.tcl assignment to a named pin, e.g. an LVDS sys_clk, takes precedence.
if {$family in {"Agilex 3" "Agilex 5"}} {
    set_instance_assignment -name IO_STANDARD $io_standard -to *
}

# Large devices hold more than the default 5000 iterations of a design's
# parameterized loops (error 10106), e.g. multi_adder's adder chain.
set_global_assignment -name VERILOG_CONSTANT_LOOP_LIMIT 1000000

foreach src [lsort [glob $root_dir/$design/src/*.sv]] {
    set_global_assignment -name SYSTEMVERILOG_FILE $src
}

if {![info exists fit_clock_mhz]} {
    set fit_clock_mhz 50
}
set period [open fit_clock_period_ns.txt w]
puts $period [format %.3f [expr {1000.0 / $fit_clock_mhz}]]
close $period

set generics [open vsim_generics.f w]
foreach {name value} $parameters {
    set_parameter -name $name $value
    puts $generics "-g$name=$value"
}
if {[info exists power_sim_cycles]} {
    puts $generics "-gNUM_CYCLES=$power_sim_cycles"
}
close $generics

# Simulation atoms are named after the family (e.g. "Cyclone IV E" ->
# cycloneive_atoms.v), except MAX 10, which uses the 55 nm library.
set sim_lib [string map {" " ""} [string tolower $family]]
if {$family eq "MAX 10"} {
    set sim_lib fiftyfivenm
}
set sim_lib_dir $::env(QUARTUS_ROOTDIR)/eda/sim_lib
set atoms [open sim_atoms.txt w]
puts $atoms $sim_lib_dir/${sim_lib}_atoms.v
# Newer families split out encrypted cell models for Questa.
if {[file exists $sim_lib_dir/mentor/${sim_lib}_atoms_ncrypt.v]} {
    puts $atoms $sim_lib_dir/mentor/${sim_lib}_atoms_ncrypt.v
}
puts $atoms $sim_lib_dir/altera_primitives.v
close $atoms

# Power Analyzer conditions used for docs/results.md: typical device, Tj = 70 C.
# Toggle rates are selected per power run by power_input.tcl: vectorless by
# default, or from a gate-level simulation with build.sh --power-sim.
set_global_assignment -name POWER_AUTO_COMPUTE_TJ OFF
set_global_assignment -name POWER_TJ_VALUE 70
set_global_assignment -name POWER_USE_DEVICE_CHARACTERISTICS TYPICAL

# SDC_FILE must stay last: Quartus reads SDC files in .qsf order.
set_global_assignment -name SDC_FILE $synth_dir/$design.sdc

project_close
