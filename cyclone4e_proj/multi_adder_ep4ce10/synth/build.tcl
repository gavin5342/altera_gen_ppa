# multi_adder on the EP4CE10U14I7: two 8-bit adders per 16-LE LAB fill 99% of the LEs.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone4e_proj/multi_adder_ep4ce10

set device EP4CE10U14I7
set parameters {WIDTH 8 NUM_ADDERS 1280 NUM_OUTPUTS 16}
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# A 350 MHz trial fit reached 332.8 MHz (unrestricted).
set fit_clock_mhz 315
# A 3.3-V LVCMOS sys_clk pin restricts Fmax to its 250 MHz toggle rate; LVDS does not.
set_instance_assignment -name IO_STANDARD LVDS -to sys_clk
