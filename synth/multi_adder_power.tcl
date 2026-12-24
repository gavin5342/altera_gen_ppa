# Vectorless power settings for multi_adder, sourced by power_input.tcl with
# the project open. The benchmark feeds data_i with random data, so each bit
# changes on half of the clocks.
set_global_assignment -name POWER_DEFAULT_INPUT_IO_TOGGLE_RATE 50%

# Quartus Prime Pro has no vectorless estimation for Agilex 3 and Agilex 5
# (warning 215012), so internal nodes take the default toggle rate instead of
# following the inputs. Vectorless estimation of multi_adder on every family
# that has it averages about 50% of the clock (49.4-50.6%; 64% on MAX V).
if {[get_global_assignment -name FAMILY] in {"Agilex 3" "Agilex 5"}} {
    set_global_assignment -name POWER_DEFAULT_TOGGLE_RATE 50%
}
