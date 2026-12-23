# Creates the pulse_cnt_5m2210 Quartus project in the current directory.
# Run from synth/gen/ (build.sh does this). This script is the tracked source of
# the .qsf; the generated .qpf/.qsf in synth/gen/ are not tracked.
# Paths are relative to synth/gen/.

project_new pulse_cnt_5m2210 -overwrite

set_global_assignment -name FAMILY "MAX V"
set_global_assignment -name DEVICE 5M2210ZF256C4
set_global_assignment -name TOP_LEVEL_ENTITY pulse_cnt
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name NUM_PARALLEL_PROCESSORS ALL

# The default drives unused pins to ground, which could fight the board while
# pin locations are unassigned.
set_global_assignment -name RESERVE_ALL_UNUSED_PINS "AS INPUT TRI-STATED"

set_global_assignment -name SYSTEMVERILOG_FILE ../../../../pulse_cnt/src/pulse_cnt.sv

# Design parameters for this build.
set_parameter -name WIDTH 15
set_parameter -name NUM_CHANNELS 50

# Power Analyzer conditions used for docs/results.md: typical device, Tj = 70 C.
# Input toggle rates use the Quartus default (12.5%), propagated vectorlessly.
set_global_assignment -name POWER_AUTO_COMPUTE_TJ OFF
set_global_assignment -name POWER_TJ_VALUE 70
set_global_assignment -name POWER_USE_DEVICE_CHARACTERISTICS TYPICAL
set_global_assignment -name POWER_DEFAULT_INPUT_IO_TOGGLE_RATE "12.5%"

foreach pin {sys_clk pulse_in[*] cs_n miso[*]} {
    set_instance_assignment -name IO_STANDARD "3.3-V LVCMOS" -to $pin
}

# Pin locations are chosen by the Fitter for now. To back-annotate, copy the
# chosen locations from output_files/pulse_cnt_5m2210.pin into lines here:
#   set_location_assignment PIN_<n> -to <port>

# SDC_FILE must stay last: Quartus reads SDC files in .qsf order.
set_global_assignment -name SDC_FILE ../pulse_cnt.sdc

project_close
