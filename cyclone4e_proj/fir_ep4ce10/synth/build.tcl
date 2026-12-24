# fir on the EP4CE10U14I7: 36 DSP multipliers (78%): 5 filters with M9K delay lines and register coefficients, 1 with M9K coefficients (36 M9Ks, 78%); logic filled by 4 filters with logic multipliers and delay lines.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone4e_proj/fir_ep4ce10

set device EP4CE10U14I7
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 6 NUM_FILTERS 10 NUM_CHANNELS 12 NUM_COEF_REG_FILTERS 9 RAM_STYLE M9K NUM_LOGIC_RAM_FILTERS 4 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 4 LOGIC_MUL_LATENCY 3}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# A 400 MHz trial fit (16 channels) reached 241.1 MHz (unrestricted); a fit at 230 MHz
# with 12 channels reached 222.6 MHz, short of its target.
set fit_clock_mhz 215
