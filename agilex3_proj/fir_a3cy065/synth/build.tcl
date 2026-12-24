# fir on the A3CY065BM12AE6S: 74 DSP blocks (79%, four multipliers each): 20 filters with M20K delay lines (140 M20Ks, 78%), 17 with logic delay lines; logic filled by 5 filters with logic multipliers and delay lines. Every filter keeps register coefficients.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex3_proj/fir_a3cy065

set device A3CY065BM12AE6S
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 8 NUM_FILTERS 42 NUM_CHANNELS 16 NUM_COEF_REG_FILTERS 42 RAM_STYLE M20K NUM_LOGIC_RAM_FILTERS 22 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 5 LOGIC_MUL_LATENCY 3}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# A 600 MHz trial fit with 7 logic filters (90% of the ALMs) reached 414.94 MHz
# restricted (540.54 MHz unrestricted), capped by the minimum period of the core
# registers, so an LVDS clock would not lift it.
set fit_clock_mhz 400
