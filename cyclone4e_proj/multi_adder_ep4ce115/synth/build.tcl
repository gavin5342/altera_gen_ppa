# multi_adder on the EP4CE115F23C7: two 8-bit adders per 16-LE LAB fill 100% of the LEs.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone4e_proj/multi_adder_ep4ce115

set device EP4CE115F23C7
set parameters {WIDTH 8 NUM_ADDERS 14300 NUM_OUTPUTS 16}
# 200 clocks of gate-level power simulation keep it near 10 minutes per run.
set power_sim_cycles 200
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# A 350 MHz trial fit reached 293.8 MHz (unrestricted).
set fit_clock_mhz 280
# A 3.3-V LVCMOS sys_clk pin restricts Fmax to its 250 MHz toggle rate; LVDS does not.
set_instance_assignment -name IO_STANDARD LVDS -to sys_clk
