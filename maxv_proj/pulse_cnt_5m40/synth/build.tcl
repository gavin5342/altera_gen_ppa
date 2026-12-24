# pulse_cnt on the 5M40ZM64C4: one 15-bit channel.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh maxv_proj/pulse_cnt_5m40

set device 5M40ZM64C4
set parameters {WIDTH 15 NUM_CHANNELS 1}
# Clocked at 0.8 x the practical Fmax: a 250 MHz trial fit reached 105.9 MHz.
# The device's practical Fmax, also used by synth/build.sh for the other designs'
# power at the practical Fmax.
set practical_fmax_mhz 105.9
set fit_clock_mhz 84
# With 39 of 40 LEs used, Fmax depends on the Fitter seed: at 84 MHz the default
# seed (1) reached 79.2 MHz and seeds 2-7 reached 93.5, 79.4, 95.4, 90.4, 118.0
# and 117.4 MHz. Seed 2 is the first that meets 84 MHz.
set_global_assignment -name SEED 2
