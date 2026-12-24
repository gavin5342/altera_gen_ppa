# multi_adder on the A5EC013BM16AE4S: two 8-bit adders (4 ALMs each) per 10-ALM LAB
# fill all 4680 LABs; 9360 adders needed two LABs more than the device has.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex5_proj/multi_adder_a5ec013

set device A5EC013BM16AE4S
set parameters {WIDTH 8 NUM_ADDERS 9356 NUM_OUTPUTS 16}
# 200 clocks of gate-level power simulation, as on the other large devices.
set power_sim_cycles 200
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# An 800 MHz trial fit reached 619.58 MHz restricted (796.18 MHz unrestricted),
# capped by the minimum pulse width of the core registers, so an LVDS clock
# would not lift it.
set fit_clock_mhz 600
