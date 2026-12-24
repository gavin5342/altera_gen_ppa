# fir on the A5EC065AB23AE1V: 676 DSP blocks (80%, four multipliers each): 184 filters with M20K delay lines (1288 M20Ks, 80%), 154 with logic delay lines; logic filled by 54 filters with logic multipliers and delay lines. Every filter keeps register coefficients.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex5_proj/fir_a5ec065

set device A5EC065AB23AE1V
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 8 NUM_FILTERS 392 NUM_CHANNELS 16 NUM_COEF_REG_FILTERS 392 RAM_STYLE M20K NUM_LOGIC_RAM_FILTERS 208 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 54 LOGIC_MUL_LATENCY 3}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# An 800 MHz trial fit (80% of the ALMs) reached 559.28 MHz restricted
# (648.93 MHz unrestricted), capped by a minimum period restriction of the core
# (not the sys_clk pin), so an LVDS clock would not lift it.
set fit_clock_mhz 540
