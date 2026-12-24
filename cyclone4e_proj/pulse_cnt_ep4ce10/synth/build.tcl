# pulse_cnt on the EP4CE10U14I7: 85 15-bit channels, limited by user I/O pins (172 of 180).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone4e_proj/pulse_cnt_ep4ce10

set device EP4CE10U14I7
set parameters {WIDTH 15 NUM_CHANNELS 85}
# Clocked at 0.8 x the practical Fmax: a 400 MHz trial fit reached 265.8 MHz
# unrestricted, restricted to 250 MHz by the 3.3-V LVCMOS sys_clk toggle rate.
# An LVDS sys_clk does not fit: its pin pair leaves one pulse_in unplaced.
# The device's practical Fmax, also used by synth/build.sh for the other designs'
# power at the practical Fmax.
set practical_fmax_mhz 250.0
set fit_clock_mhz 200
