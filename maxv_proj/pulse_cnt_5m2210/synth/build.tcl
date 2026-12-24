# pulse_cnt on the 5M2210ZF256C4: 50 15-bit channels.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh maxv_proj/pulse_cnt_5m2210

set device 5M2210ZF256C4
set parameters {WIDTH 15 NUM_CHANNELS 50}
# Clocked at 0.8 x the practical Fmax: a 250 MHz trial fit reached 148.6 MHz.
# The device's practical Fmax, also used by synth/build.sh for the other designs'
# power at the practical Fmax.
set practical_fmax_mhz 148.6
set fit_clock_mhz 118
