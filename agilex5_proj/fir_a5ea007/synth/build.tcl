# fir on the A5EA007BB15AE4S: 74 DSP blocks (79%, four multipliers each): 20 filters with M20K delay lines (140 M20Ks, 78%), 17 with logic delay lines; logic filled by 5 filters with logic multipliers and delay lines. Every filter keeps register coefficients.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex5_proj/fir_a5ea007

set device A5EA007BB15AE4S
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 8 NUM_FILTERS 42 NUM_CHANNELS 16 NUM_COEF_REG_FILTERS 42 RAM_STYLE M20K NUM_LOGIC_RAM_FILTERS 22 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 5 LOGIC_MUL_LATENCY 3}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# An 800 MHz trial fit (81% of the ALMs) reached 556.79 MHz restricted
# (556.79 MHz unrestricted), set by the logic, not by a device limit.
set fit_clock_mhz 540
