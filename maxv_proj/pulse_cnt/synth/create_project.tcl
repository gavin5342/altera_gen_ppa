# Creates the pulse_cnt Quartus project in the current directory.
# Run from synth/gen/ (build.sh does this). This script is the tracked source of
# the .qsf; the generated .qpf/.qsf in synth/gen/ are not tracked.
# Paths are relative to synth/gen/.

project_new pulse_cnt -overwrite

set_global_assignment -name FAMILY "MAX V"
set_global_assignment -name DEVICE 5M40ZM64C4
set_global_assignment -name TOP_LEVEL_ENTITY pulse_cnt
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name NUM_PARALLEL_PROCESSORS ALL

# The default drives unused pins to ground, which could fight the board while
# pin locations are unassigned.
set_global_assignment -name RESERVE_ALL_UNUSED_PINS "AS INPUT TRI-STATED"

set_global_assignment -name SYSTEMVERILOG_FILE ../../src/pulse_cnt.sv

foreach pin {sys_clk pulse_in cs_n miso} {
    set_instance_assignment -name IO_STANDARD "3.3-V LVCMOS" -to $pin
}

# Pin locations are chosen by the Fitter for now. To back-annotate, copy the
# chosen locations from output_files/pulse_cnt.pin into lines here:
#   set_location_assignment PIN_<n> -to <port>

# SDC_FILE must stay last: Quartus reads SDC files in .qsf order.
set_global_assignment -name SDC_FILE ../pulse_cnt.sdc

project_close
