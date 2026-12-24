# fir on the 10M50DAF256I6G: 232 DSP multipliers (81%): 21 filters with M9K delay lines and register coefficients (147 M9Ks, 81%), 8 with logic delay lines; logic filled by 9 filters with logic multipliers and delay lines.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh max10_proj/fir_10m50

set device 10M50DAF256I6G
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 8 NUM_FILTERS 38 NUM_CHANNELS 16 NUM_COEF_REG_FILTERS 38 RAM_STYLE M9K NUM_LOGIC_RAM_FILTERS 17 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 9 LOGIC_MUL_LATENCY 3}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# A 400 MHz trial fit (10 logic filters) reached 223.5 MHz (unrestricted).
set fit_clock_mhz 212
