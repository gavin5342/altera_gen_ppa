# fir on the 10CX220YU484E6G: 152 DSP blocks (79%, two multipliers each): 13 filters with M20K delay lines and register coefficients, 25 with M20K coefficients (466 M20Ks, 79%); logic filled by 76 filters with logic multipliers and delay lines.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh cyclone10gx_proj/fir_10cx220

set device 10CX220YU484E6G
set parameters {DATA_TYPE INT MULT_WIDTH 8 NUM_TAPS 8 NUM_FILTERS 114 NUM_CHANNELS 16 NUM_COEF_REG_FILTERS 89 RAM_STYLE M20K NUM_LOGIC_RAM_FILTERS 76 LOGIC_RAM_STYLE logic NUM_LOGIC_MULT_FILTERS 76 LOGIC_MUL_LATENCY 3}
# Fit for speed, not 50 MHz, so the reported Fmax is what the filters can reach.
# A 500 MHz trial fit reached 286.45 MHz (not restricted, so the 1.8 V sys_clk
# pin needs no LVDS), but a build at 278 MHz reached only 261.99 MHz, with
# near-critical paths spread over delay lines, adder trees and logic
# multipliers. Fits at 262 and 270 MHz reached 276.85 and 277.24 MHz.
set fit_clock_mhz 262
