# pulse_cnt on the A5EA007BB15AE4S: 39 15-bit channels, limited by 1.8 V HVIO pins (80 of 80).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex5_proj/pulse_cnt_a5ea007

set device A5EA007BB15AE4S
set parameters {WIDTH 15 NUM_CHANNELS 39}
# Clocked at 0.8 x the practical Fmax: an 800 MHz trial fit reached 592.07 MHz
# restricted (592.07 MHz unrestricted), set by the logic, not by a device limit.
# The device's practical Fmax, also used by synth/build.sh for the other designs'
# power at the practical Fmax.
set practical_fmax_mhz 592.07
set fit_clock_mhz 473
