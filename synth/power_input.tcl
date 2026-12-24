# Selects the Power Analyzer's toggle-rate source for a build.
# Run from the build's synth/gen/ with:
#   quartus_sh -t power_input.tcl <project>                       vectorless
#   quartus_sh -t power_input.tcl <project> <vcd> <start_ns>      VCD from start_ns to end of file
# Vectorless runs use the Quartus default input toggle rate (12.5%) unless
# <design>_power.tcl in this directory sets the design's input activity.

lassign $quartus(args) project vcd start_ns
set synth_dir [file dirname [file normalize [info script]]]

project_open $project
set top [get_global_assignment -name TOP_LEVEL_ENTITY]

foreach_in_collection a [get_all_global_assignments -name POWER_INPUT_FILE_NAME] {
    set old [lindex $a 0]
    foreach name {POWER_INPUT_FILE_NAME POWER_INPUT_FILE_TYPE POWER_VCD_FILE_START_TIME} {
        set_global_assignment -name $name -section_id $old -remove
    }
    set_instance_assignment -name POWER_READ_INPUT_FILE $old -to $top -remove
}
set_global_assignment -name POWER_DEFAULT_INPUT_IO_TOGGLE_RATE -remove
set_global_assignment -name POWER_DEFAULT_TOGGLE_RATE -remove

if {$vcd eq ""} {
    set_global_assignment -name POWER_USE_INPUT_FILES OFF
    if {[file exists $synth_dir/${top}_power.tcl]} {
        source $synth_dir/${top}_power.tcl
    }
} else {
    set_global_assignment -name POWER_USE_INPUT_FILES ON
    set_global_assignment -name POWER_INPUT_FILE_NAME $vcd -section_id $vcd
    set_global_assignment -name POWER_INPUT_FILE_TYPE VCD -section_id $vcd
    set_global_assignment -name POWER_VCD_FILE_START_TIME "$start_ns ns" -section_id $vcd
    set_instance_assignment -name POWER_READ_INPUT_FILE $vcd -to $top
}

export_assignments
project_close
