# multi_adder on the 10CX220YU484E6G: two 8-bit adders (4 ALMs each) per 10-ALM LAB fill 99% of the 8033 LABs.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: source setup_env_pro.sh; synth/build.sh cyclone10gx_proj/multi_adder_10cx220

set device 10CX220YU484E6G
set parameters {WIDTH 8 NUM_ADDERS 15900 NUM_OUTPUTS 16}
# 200 clocks of gate-level power simulation, as on the other large devices.
set power_sim_cycles 200
# Fit for speed, not 50 MHz, so the reported Fmax is what the adders can reach.
# 600 MHz trial fits reached 309.3 MHz (15900 adders), 322.9 MHz (15800),
# 319.2 MHz (15600) and 324.4 MHz (7800), so utilization does not clearly limit
# Fmax; the 1.8 V sys_clk pin does not restrict it. 16040 adders did not fit
# (8026 of 8033 LABs, Fitter error 25153). The worst paths are adder-to-adder
# hops across a 31-column gap (X36 to X67). With PIPE_INTERVAL 2, 700 MHz trials
# reached 370.5 and 353.0 MHz (seeds 1, 2); PIPE_INTERVAL 8 reached 322.6 MHz,
# and PIPE_INTERVAL 1 with 13500 adders 345.5 MHz. Pipeline registers cost
# energy per add, so none are used.
set fit_clock_mhz 305
