# multi_adder on the 5M2210ZF256C4: one 8-bit adder per LAB (221), 16 MSBs to pins.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh maxv_proj/multi_adder_5m2210

set device 5M2210ZF256C4
set parameters {WIDTH 8 NUM_ADDERS 221 NUM_OUTPUTS 16}
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# A 250 MHz trial fit reached 193.0 MHz.
set fit_clock_mhz 185
