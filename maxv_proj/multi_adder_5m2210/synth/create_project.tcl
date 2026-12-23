# Creates the multi_adder_5m2210 Quartus project in the current directory.
# Run from synth/gen/ (build.sh does this). This script is the tracked source of
# the .qsf; the generated .qpf/.qsf in synth/gen/ are not tracked.
# Paths are relative to synth/gen/.

project_new multi_adder_5m2210 -overwrite

set_global_assignment -name FAMILY "MAX V"
set_global_assignment -name DEVICE 5M2210ZF256C4
set_global_assignment -name TOP_LEVEL_ENTITY multi_adder
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name NUM_PARALLEL_PROCESSORS ALL

# The default drives unused pins to ground, which could fight the board while
# pin locations are unassigned.
set_global_assignment -name RESERVE_ALL_UNUSED_PINS "AS INPUT TRI-STATED"

set_global_assignment -name SYSTEMVERILOG_FILE ../../../../multi_adder/src/multi_adder.sv

# Design parameters for this build.
set_parameter -name WIDTH 8
set_parameter -name NUM_ADDERS 221
set_parameter -name NUM_OUTPUTS 16

# Power Analyzer conditions used for docs/results.md: typical device, Tj = 70 C.
# data_i is random data in the benchmark, so each input bit toggles on half the
# clocks (50%); internal toggle rates are propagated vectorlessly from it.
set_global_assignment -name POWER_AUTO_COMPUTE_TJ OFF
set_global_assignment -name POWER_TJ_VALUE 70
set_global_assignment -name POWER_USE_DEVICE_CHARACTERISTICS TYPICAL
set_global_assignment -name POWER_DEFAULT_INPUT_IO_TOGGLE_RATE "50%"

foreach pin {sys_clk data_i[*] msb_o[*]} {
    set_instance_assignment -name IO_STANDARD "3.3-V LVCMOS" -to $pin
}

# Pin locations are chosen by the Fitter for now. To back-annotate, copy the
# chosen locations from output_files/multi_adder_5m2210.pin into lines here:
#   set_location_assignment PIN_<n> -to <port>

# SDC_FILE must stay last: Quartus reads SDC files in .qsf order.
set_global_assignment -name SDC_FILE ../multi_adder.sdc

project_close
