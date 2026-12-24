# MULTI ADDER — Cyclone 10 GX 10CX220 build
Quartus Prime Pro build of [`multi_adder`](../../multi_adder/) for the Cyclone 10 GX device in this study. The functional specification, RTL, testbench and simulation are in [`multi_adder/`](../../multi_adder/); this directory holds only the build settings.

## Target device and parameters
10CX220YU484E6G with `WIDTH` = 8, `NUM_ADDERS` = 15900, `NUM_OUTPUTS` = 16 (set in `synth/build.tcl`). The ordering code is 10CX220YU19E6G; Quartus names the same part 10CX220YU484E6G. This uses 63,600 of 80,330 ALMs (79%) and 7959 of 8033 LABs (99%).

An 8-bit adder takes 4 ALMs, and the Fitter places two adders in each 10-ALM LAB, so the LAB count is the limit and ALM use stops at about 80%. 16066 adders needed 8036 LABs, and 16040 adders (8026 LABs) stopped the Fitter for high LAB utilization (error 25153), so the build leaves a few LABs free. Only the last 16 adders drive pins.

The embedded RAM and DSP blocks and the transceivers are not used.

## Build
From the repository root run `source setup_env_pro.sh`, then `synth/build.sh cyclone10gx_proj/multi_adder_10cx220`. Cyclone 10 GX needs Quartus Prime Pro, so `QUARTUS_ROOTDIR` must point at the Pro install; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`multi_adder.sdc`](../../synth/multi_adder.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `multi_adder_10cx220` in `synth/gen/`, compiles it with the clock at 305 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/multi_adder_10cx220.fmax.pow.summary`), at the device's practical Fmax (`synth/gen/output_files/multi_adder_10cx220.practical.pow.summary`; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`synth/gen/output_files/multi_adder_10cx220.f50.pow.summary`, `.f100.pow.summary`) and at the fit clock (report `synth/gen/output_files/multi_adder_10cx220.pow.summary`). Toggle rates are vectorless, with every input toggling on 50% of the clocks to match random `data_i` ([`multi_adder_power.tcl`](../../synth/multi_adder_power.tcl)). The programming file is `synth/gen/output_files/multi_adder_10cx220.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

`data_i` and `msb_o` are false paths in [`multi_adder.sdc`](../../synth/multi_adder.sdc): they only feed and observe the adders in this benchmark, so Fmax is set by the register-to-register adder paths. The build reports 308.83 MHz at the slowest corner, with no restriction. The critical paths are long routes between consecutive adders placed far apart in the chain, where it crosses a 31-column gap (X36 to X67).

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 600 MHz reached 309.3 MHz, so `fit_clock_mhz` is set to 305 MHz, which the build meets with no negative slack. Utilization does not clearly limit Fmax: 600 MHz trials reached 322.9 MHz with 15800 adders, 319.2 MHz with 15600 and 324.4 MHz with half the device (7800), within the fit-to-fit spread. With `PIPE_INTERVAL` = 2, 700 MHz trials reached 370.5 and 353.0 MHz (Fitter seeds 1, 2) and a full build 345.54 MHz, but the pipeline registers toggle every clock and raise energy per add (by 18-25% on Cyclone V), so the build does not use them. `PIPE_INTERVAL` = 8 reached 322.6 MHz, and a register after every adder, with 13500 adders to fit, 345.5 MHz: there the pipeline register stays on one side of the gap, so the crossing is a register-to-register route of about 1.9 ns that no pipeline register can split. Cyclone 10 GX has no Hyper-Registers in its routing. The `sys_clk` pin does not restrict Fmax, so it stays a 1.8 V single-ended pin.

## Pins
All pins use the 1.8 V I/O standard, set for Cyclone 10 GX by [`create_project.tcl`](../../synth/create_project.tcl). The Fitter places them in banks 2A and 2J, both at 1.8 V VCCIO. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../multi_adder/README.md#ports) for the pin functions.
