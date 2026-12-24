# multi_adder on the A3CY065BM12AE6S: two 8-bit adders (4 ALMs each) per 10-ALM LAB fill all 2340 LABs.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh agilex3_proj/multi_adder_a3cy065

set device A3CY065BM12AE6S
set parameters {WIDTH 8 NUM_ADDERS 4680 NUM_OUTPUTS 16}
# 200 clocks of gate-level power simulation, as on the other large devices.
set power_sim_cycles 200
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# An 800 MHz trial fit reached 414.94 MHz restricted (774.0 MHz unrestricted),
# capped by the minimum period of the core registers, so an LVDS clock would
# not lift it.
set fit_clock_mhz 400
