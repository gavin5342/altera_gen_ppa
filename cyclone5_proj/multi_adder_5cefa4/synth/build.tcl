# multi_adder on the 5CEFA4M13C6: two 8-bit adders (4 ALMs each) per 10-ALM LAB fill 1845 of 1848 LABs.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone5_proj/multi_adder_5cefa4

set device 5CEFA4M13C6
set parameters {WIDTH 8 NUM_ADDERS 3690 NUM_OUTPUTS 16}
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# A 400 MHz trial fit reached 322.3 MHz.
set fit_clock_mhz 305
