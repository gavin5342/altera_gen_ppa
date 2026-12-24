# fir on the 10M02DCV36C7G: 24 DSP multipliers (75%): 2 filters with M9K delay lines (10 M9Ks, 83%) and 2 with logic delay lines, all with register coefficients; coefficients load over 8 clocks and data_o is folded to 2 bits to fit 19 pins.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh max10_proj/fir_10m02

set device 10M02DCV36C7G
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 6 NUM_FILTERS 4 NUM_CHANNELS 9 NUM_COEF_REG_FILTERS 4 RAM_STYLE M9K NUM_LOGIC_RAM_FILTERS 2 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 0 COEF_LOAD_CLOCKS 8 OUT_WIDTH 2}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# A 400 MHz trial fit reached 254.8 MHz (unrestricted).
set fit_clock_mhz 240
# A 3.3-V LVCMOS sys_clk pin restricts Fmax to its 250 MHz toggle rate; LVDS does not.
set_instance_assignment -name IO_STANDARD LVDS -to sys_clk
