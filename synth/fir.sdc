# Timing constraints for fir: single clock domain, 50 MHz by default.

# build.sh sets SYS_CLK_PERIOD_NS to the build's fit_clock_mhz for the compile
# and timing closure, and to each power clock for the Power Analyzer.
set sys_clk_period 20.000
if {[info exists ::env(SYS_CLK_PERIOD_NS)]} {
    set sys_clk_period $::env(SYS_CLK_PERIOD_NS)
}
create_clock -name sys_clk -period $sys_clk_period [get_ports {sys_clk}]
derive_clock_uncertainty

# The pins exist only to feed and observe the filters in this benchmark, so
# the I/O paths are not timed: Fmax is set by the register-to-register paths
# through the multipliers, RAMs and adder trees. sys_rst is synchronized at
# the board level (see README.md).
set_false_path -from [get_ports {sys_rst data_i[*] coef_*}]
set_false_path -to   [get_ports {data_o[*]}]
