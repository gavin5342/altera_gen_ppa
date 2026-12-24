# Timing constraints for pulse_cnt: single clock domain, 50 MHz by default.

# build.sh sets SYS_CLK_PERIOD_NS to the build's fit_clock_mhz for the compile
# and timing closure, and to each power clock for the Power Analyzer.
set sys_clk_period 20.000
if {[info exists ::env(SYS_CLK_PERIOD_NS)]} {
    set sys_clk_period $::env(SYS_CLK_PERIOD_NS)
}
create_clock -name sys_clk -period $sys_clk_period [get_ports {sys_clk}]
derive_clock_uncertainty

# Asynchronous input, captured by a two-flop synchronizer.
set_false_path -from [get_ports {pulse_in[*]}]

# PLACEHOLDER SPI budgets: no SPI master has been specified.
# Assumed: the master launches cs_n from a rising edge of sys_clk with up to
# 5 ns of clock-to-out plus board delay, and needs 5 ns setup / 0 ns hold on
# miso. Replace with the master's datasheet values once it is chosen.
set_input_delay  -clock sys_clk -max 5.000 [get_ports {cs_n}]
set_input_delay  -clock sys_clk -min 0.000 [get_ports {cs_n}]
set_output_delay -clock sys_clk -max 5.000 [get_ports {miso[*]}]
set_output_delay -clock sys_clk -min 0.000 [get_ports {miso[*]}]

# SPI I/O timing is not analysed until the budgets above are real: the delays
# keep the ports constrained, and the false paths keep the I/O paths out of
# slack and Fmax.
set_false_path -from [get_ports {cs_n}]
set_false_path -to   [get_ports {miso[*]}]
