# pulse_cnt on the 10M50DAF256I6G: 83 15-bit channels, limited by 3.3-V user I/O pins (168 of 178).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh max10_proj/pulse_cnt_10m50

set device 10M50DAF256I6G
set parameters {WIDTH 15 NUM_CHANNELS 83}
# Clocked at 0.8 x the practical Fmax: a 400 MHz trial fit reached 325.6 MHz
# with an LVDS sys_clk (297.2 MHz unrestricted, 250 MHz restricted, with 3.3-V LVCMOS).
# The device's practical Fmax, also used by synth/build.sh for the other designs'
# power at the practical Fmax.
set practical_fmax_mhz 325.6
set fit_clock_mhz 260
# A 3.3-V LVCMOS sys_clk pin restricts Fmax to its 250 MHz toggle rate; LVDS does not.
set_instance_assignment -name IO_STANDARD LVDS -to sys_clk
