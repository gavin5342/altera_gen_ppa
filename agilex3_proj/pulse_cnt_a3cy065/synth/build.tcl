# pulse_cnt on the A3CY065BM12AE6S: 79 15-bit channels, limited by 1.8 V HVIO pins (160 of 160).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex3_proj/pulse_cnt_a3cy065

set device A3CY065BM12AE6S
set parameters {WIDTH 15 NUM_CHANNELS 79}
# Clocked at 0.8 x the practical Fmax: an 800 MHz trial fit reached 414.94 MHz
# restricted (607.2 MHz unrestricted). The restriction is the minimum period of
# the core registers, not the sys_clk pin, so an LVDS clock would not lift it.
# The device's practical Fmax, also used by synth/build.sh for the other designs'
# power at the practical Fmax.
set practical_fmax_mhz 414.94
set fit_clock_mhz 331
