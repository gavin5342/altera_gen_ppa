# pulse_cnt on the 5CEFA9U19C7: 64 15-bit channels, as on the 5CEFA4.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone5_proj/pulse_cnt_5cefa9

set device 5CEFA9U19C7
set parameters {WIDTH 15 NUM_CHANNELS 64}
# Clocked at 0.8 x the practical Fmax: a 400 MHz trial fit reached 332.1 MHz.
# The device's practical Fmax, also used by synth/build.sh for the other designs'
# power at the practical Fmax.
set practical_fmax_mhz 332.1
set fit_clock_mhz 265
