# fir on the A3CW135BM16AE6S: 146 DSP blocks (79%, four multipliers each): 40 filters with M20K delay lines (280 M20Ks, 79%), 33 with logic delay lines; logic filled by 9 filters with logic multipliers and delay lines. Every filter keeps register coefficients.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex3_proj/fir_a3cw135

set device A3CW135BM16AE6S
# Coefficients over 2 clocks so the 32 pins fit the package's 40 1.8 V HVIO pins.
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 8 NUM_FILTERS 82 NUM_CHANNELS 16 NUM_COEF_REG_FILTERS 82 RAM_STYLE M20K NUM_LOGIC_RAM_FILTERS 42 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 9 LOGIC_MUL_LATENCY 3 COEF_LOAD_CLOCKS 2}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# A 600 MHz trial fit with 13 logic filters (90% of the ALMs) reached 414.94 MHz
# restricted (515.73 MHz unrestricted), capped by the minimum period of the core
# registers, so an LVDS clock would not lift it.
set fit_clock_mhz 400
