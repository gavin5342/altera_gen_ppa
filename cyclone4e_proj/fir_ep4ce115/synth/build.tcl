# fir on the EP4CE115F23C7: 424 DSP multipliers (80%): 49 filters with M9K delay lines and register coefficients (343 M9Ks, 79%), 4 with logic delay lines; logic filled by 29 filters with logic multipliers and delay lines.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone4e_proj/fir_ep4ce115

set device EP4CE115F23C7
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 8 NUM_FILTERS 82 NUM_CHANNELS 16 NUM_COEF_REG_FILTERS 82 RAM_STYLE M9K NUM_LOGIC_RAM_FILTERS 33 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 29 LOGIC_MUL_LATENCY 3}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# A 400 MHz trial fit (33 logic filters) reached 198.4 MHz (unrestricted).
set fit_clock_mhz 188
