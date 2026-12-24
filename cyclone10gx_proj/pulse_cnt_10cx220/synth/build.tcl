# pulse_cnt on the 10CX220YU484E6G: 92 15-bit channels, limited by user I/O pins (186 of 188).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh cyclone10gx_proj/pulse_cnt_10cx220

set device 10CX220YU484E6G
set parameters {WIDTH 15 NUM_CHANNELS 92}
# Clocked at 0.8 x the practical Fmax: an 850 MHz trial fit reached 636.1 MHz
# (not restricted, so the 1.8 V sys_clk pin needs no LVDS).
# The device's practical Fmax, also used by synth/build.sh for the other designs'
# power at the practical Fmax.
set practical_fmax_mhz 636.1
set fit_clock_mhz 508
