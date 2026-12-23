# Timing constraints for multi_adder: single 50 MHz clock domain.

create_clock -name sys_clk -period 20.000 [get_ports {sys_clk}]
derive_clock_uncertainty

# PLACEHOLDER I/O budgets: no source or sink device has been specified.
# Assumed: data_i is launched from a rising edge of sys_clk with up to 5 ns of
# clock-to-out plus board delay, and the sink of msb_o needs 5 ns setup / 0 ns
# hold. Replace with datasheet values once the external devices are chosen.
set_input_delay  -clock sys_clk -max 5.000 [get_ports {data_i[*]}]
set_input_delay  -clock sys_clk -min 0.000 [get_ports {data_i[*]}]
set_output_delay -clock sys_clk -max 5.000 [get_ports {msb_o[*]}]
set_output_delay -clock sys_clk -min 0.000 [get_ports {msb_o[*]}]
