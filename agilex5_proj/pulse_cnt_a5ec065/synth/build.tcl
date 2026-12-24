# pulse_cnt on the A5EC065AB23AE1V: 59 15-bit channels, limited by 1.8 V HVIO pins (120 of 120).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex5_proj/pulse_cnt_a5ec065

set device A5EC065AB23AE1V
set parameters {WIDTH 15 NUM_CHANNELS 59}
# Clocked at 0.8 x the practical Fmax: an 800 MHz trial fit reached 690.61 MHz
# restricted (809.72 MHz unrestricted). The restriction is the minimum pulse
# width of the core registers, not the sys_clk pin, so an LVDS clock would not
# lift it. The device's practical Fmax, also used by synth/build.sh for the
# other designs' power at the practical Fmax.
set practical_fmax_mhz 690.61
set fit_clock_mhz 552
