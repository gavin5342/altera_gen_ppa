# multi_adder on the 5CEFA4M13C6: two 8-bit adders (4 ALMs each) per 10-ALM LAB fill 1845 of 1848 LABs.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone5_proj/multi_adder_5cefa4

set device 5CEFA4M13C6
set parameters {WIDTH 8 NUM_ADDERS 3690 NUM_OUTPUTS 16}
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# 400 MHz trial fits reached 322.3, 302.8, 319.1 and 313.6 MHz (seeds 1-4).
# PIPE_INTERVAL 2 reached 340.6, 343.1 and 349.3 MHz (seeds 2-4) but costs
# energy per add, so it is not used.
set fit_clock_mhz 305
