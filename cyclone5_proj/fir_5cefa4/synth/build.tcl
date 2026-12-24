# fir on the 5CEFA4M13C6: 52 DSP blocks (79%, two multipliers each): 13 filters with M10K delay lines and coefficients; 3 filters with logic multipliers and M10K memory (240 M10Ks, 78%); logic filled by 16 filters with logic multipliers and delay lines.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone5_proj/fir_5cefa4

set device 5CEFA4M13C6
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 8 NUM_FILTERS 32 NUM_CHANNELS 16 NUM_COEF_REG_FILTERS 16 RAM_STYLE M10K NUM_LOGIC_RAM_FILTERS 16 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 19 LOGIC_MUL_LATENCY 3}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# A 400 MHz trial fit reached 276.9 MHz (unrestricted).
set fit_clock_mhz 262
