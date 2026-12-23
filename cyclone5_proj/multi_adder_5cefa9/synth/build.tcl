# multi_adder on the 5CEFA9U19C7: two 8-bit adders (4 ALMs each) per 10-ALM LAB fill 11350 of 11356 LABs.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone5_proj/multi_adder_5cefa9

set device 5CEFA9U19C7
set parameters {WIDTH 8 NUM_ADDERS 22700 NUM_OUTPUTS 16}
# 200 clocks of gate-level power simulation keep it near 20 minutes per run.
set power_sim_cycles 200
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# A 400 MHz trial fit reached 262.9 MHz.
set fit_clock_mhz 250
