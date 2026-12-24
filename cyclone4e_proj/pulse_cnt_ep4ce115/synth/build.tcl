# pulse_cnt on the EP4CE115F23C7: 135 15-bit channels, limited by user I/O pins (272 of 281).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone4e_proj/pulse_cnt_ep4ce115

set device EP4CE115F23C7
set parameters {WIDTH 15 NUM_CHANNELS 135}
# Clocked at 0.8 x the practical Fmax: a 400 MHz trial fit reached 271.3 MHz
# with an LVDS sys_clk (271.1 MHz unrestricted, 250 MHz restricted, with 3.3-V LVCMOS).
# The device's practical Fmax, also used by synth/build.sh for the other designs'
# power at the practical Fmax.
set practical_fmax_mhz 271.3
set fit_clock_mhz 217
# A 3.3-V LVCMOS sys_clk pin restricts Fmax to its 250 MHz toggle rate; LVDS does not.
set_instance_assignment -name IO_STANDARD LVDS -to sys_clk
