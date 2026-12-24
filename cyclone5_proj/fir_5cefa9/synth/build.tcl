# fir on the 5CEFA9U19C7: 272 DSP blocks (80%, two multipliers each): 6 filters with M10K delay lines and register coefficients, 62 with M10K coefficients (972 M10Ks, 80%); logic filled by 110 filters with logic multipliers and delay lines.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone5_proj/fir_5cefa9

set device 5CEFA9U19C7
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 8 NUM_FILTERS 178 NUM_CHANNELS 16 NUM_COEF_REG_FILTERS 116 RAM_STYLE M10K NUM_LOGIC_RAM_FILTERS 110 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 110 LOGIC_MUL_LATENCY 3}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# A 400 MHz trial fit reached 225.7 MHz (unrestricted).
set fit_clock_mhz 214
