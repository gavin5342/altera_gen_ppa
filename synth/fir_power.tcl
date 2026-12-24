# Vectorless power settings for fir, sourced by power_input.tcl with the
# project open. In operation data_i carries a random sample every clock, so
# each bit changes on half of the clocks; the coefficient and reset inputs
# are static once the coefficients are loaded.
set_global_assignment -name POWER_DEFAULT_INPUT_IO_TOGGLE_RATE 0%

# The Power Analyzer ignores wildcard targets, so assign each data_i pin,
# named from the fitter's pin report.
set pin_file output_files/$project.pin
if {![file exists $pin_file]} {
    error "fir_power.tcl: $pin_file not found; compile the project first"
}
set fh [open $pin_file]
set pins [regexp -all -inline -line {^data_i\[\d+\]} [read $fh]]
close $fh
if {[llength $pins] == 0} {
    error "fir_power.tcl: no data_i pins in $pin_file"
}
foreach pin $pins {
    set_instance_assignment -name POWER_TOGGLE_RATE_PERCENTAGE 50 -to $pin
}
