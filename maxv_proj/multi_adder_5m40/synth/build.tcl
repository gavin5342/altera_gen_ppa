# multi_adder on the 5M40ZM64C4: 4 8-bit adders fill all 40 LEs.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh maxv_proj/multi_adder_5m40

set device 5M40ZM64C4
set parameters {WIDTH 8 NUM_ADDERS 4 NUM_OUTPUTS 4}
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# A 250 MHz trial fit reached 173.1 MHz.
set fit_clock_mhz 165
