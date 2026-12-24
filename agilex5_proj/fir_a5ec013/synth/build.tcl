# fir on the A5EC013BM16AE4S: 150 DSP blocks (80%, four multipliers each): 40 filters with M20K delay lines (280 M20Ks, 78%), 35 with logic delay lines; logic filled by 9 filters with logic multipliers and delay lines. Every filter keeps register coefficients.
# Coefficient ports take 2 clocks per write so the pins fit the 40 HVIO pins.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex5_proj/fir_a5ec013

set device A5EC013BM16AE4S
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 8 NUM_FILTERS 84 NUM_CHANNELS 16 NUM_COEF_REG_FILTERS 84 RAM_STYLE M20K NUM_LOGIC_RAM_FILTERS 44 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 9 LOGIC_MUL_LATENCY 3 COEF_LOAD_CLOCKS 2}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# An 800 MHz trial fit (82% of the ALMs) reached 514.4 MHz restricted
# (555.86 MHz unrestricted), capped by a minimum period restriction of the core
# (not the sys_clk pin), so an LVDS clock would not lift it.
set fit_clock_mhz 500
