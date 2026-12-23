# multi_adder on the 10M02DCV36C7G: two 8-bit adders per 16-LE LAB fill 99% of the LEs; only 10 MSBs to pins (19 free 3.3-V I/O).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh max10_proj/multi_adder_10m02

set device 10M02DCV36C7G
set parameters {WIDTH 8 NUM_ADDERS 285 NUM_OUTPUTS 10}
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# A 350 MHz trial fit reached 329.4 MHz (unrestricted).
set fit_clock_mhz 310
# A 3.3-V LVCMOS sys_clk pin restricts Fmax to its 250 MHz toggle rate; LVDS does not.
set_instance_assignment -name IO_STANDARD LVDS -to sys_clk
