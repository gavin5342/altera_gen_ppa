# pulse_cnt on the A5EC013BM16AE4S: 19 15-bit channels, limited by 1.8 V HVIO pins (40 of 40).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex5_proj/pulse_cnt_a5ec013

set device A5EC013BM16AE4S
set parameters {WIDTH 15 NUM_CHANNELS 19}
# Clocked at 0.8 x the practical Fmax: an 800 MHz trial fit reached 619.58 MHz
# restricted (619.58 MHz unrestricted), set by the logic, not by a device limit.
# The device's practical Fmax, also used by synth/build.sh for the other designs'
# power at the practical Fmax.
set practical_fmax_mhz 619.58
set fit_clock_mhz 495
