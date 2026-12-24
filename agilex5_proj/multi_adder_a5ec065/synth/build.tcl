# multi_adder on the A5EC065AB23AE1V: two 8-bit adders (4 ALMs each) per 10-ALM LAB
# fill 22234 of the 22240 LABs; 44480 and 44474 adders needed 3 and 2 LABs more
# than the device has.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex5_proj/multi_adder_a5ec065

set device A5EC065AB23AE1V
set parameters {WIDTH 8 NUM_ADDERS 44440 NUM_OUTPUTS 16}
# 200 clocks of gate-level power simulation, as on the other large devices.
set power_sim_cycles 200
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# An 800 MHz trial fit reached 692.52 MHz restricted (957.85 MHz unrestricted),
# capped by the minimum pulse width of the core registers, so an LVDS clock
# would not lift it.
set fit_clock_mhz 670
