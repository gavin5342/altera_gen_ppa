# MULTI ADDER — Cyclone V 5CEFA4 build
Quartus Prime Lite build of [`multi_adder`](../../multi_adder/) for the smallest Cyclone V device in this study. The functional specification, RTL, testbench and simulation are in [`multi_adder/`](../../multi_adder/); this directory holds only the build settings.

## Target device and parameters
5CEFA4M13C6 with `WIDTH` = 8, `NUM_ADDERS` = 3690, `NUM_OUTPUTS` = 16 (set in `synth/build.tcl`). This uses 14,761 of 18,480 ALMs (80%) and 1845 of 1848 LABs.

An 8-bit adder takes 4 ALMs, and the Fitter places two adders in each 10-ALM LAB, so the LAB count is the limit and ALM use stops at about 80%. 4000 adders failed, needing 2000 LABs. Only the last 16 adders drive pins.

The embedded RAM and DSP blocks are not used.

## Build
From the repository root run `synth/build.sh cyclone5_proj/multi_adder_5cefa4`. It needs `QUARTUS_ROOTDIR`, plus `QUESTA_ROOTDIR` and `SALT_LICENSE_SERVER` for `--power-sim`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`multi_adder.sdc`](../../synth/multi_adder.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `multi_adder_5cefa4` in `synth/gen/`, compiles it with the clock at 305 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/multi_adder_5cefa4.fmax.pow.summary`), at the device's practical Fmax (`synth/gen/output_files/multi_adder_5cefa4.practical.pow.summary`; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`synth/gen/output_files/multi_adder_5cefa4.f50.pow.summary`, `.f100.pow.summary`) and at the fit clock (report `synth/gen/output_files/multi_adder_5cefa4.pow.summary`). Toggle rates are vectorless, with every input toggling on 50% of the clocks to match random `data_i` ([`multi_adder_power.tcl`](../../synth/multi_adder_power.tcl)). With `synth/build.sh --power-sim` each run instead takes every toggle rate from a zero-delay gate-level simulation of the fitted netlist (Quartus Lite writes no SDF timing for this family, so carry-chain glitches are filtered rather than simulated; see [results](../../docs/results.md)) at that clock, driven with 1000 clocks of random `data_i` by [`multi_adder_power_tb.sv`](../../multi_adder/tb/multi_adder_power_tb.sv); see [Power estimation method](../../docs/results.md#power-estimation-method) for how the two compare. The programming file is `synth/gen/output_files/multi_adder_5cefa4.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

`data_i` and `msb_o` are false paths in [`multi_adder.sdc`](../../synth/multi_adder.sdc): they only feed and observe the adders in this benchmark, so Fmax is set by the register-to-register adder paths: 334.22 MHz at the slowest corner.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. Trial compiles over-constrained to 400 MHz reached 322.3, 302.8, 319.1 and 313.6 MHz (Fitter seeds 1-4), so `fit_clock_mhz` is set to 305 MHz, which the build meets with no negative slack. The critical paths are routes between consecutive adders, each adder's sum register placed in the next LAB along the chain. With `PIPE_INTERVAL` = 2 the same trials reached 340.6, 343.1 and 349.3 MHz (seeds 2-4), about 10% more, and a full build reached 359.97 MHz, but the pipeline registers raised energy per add at Fmax from 1.47 to 1.73 pJ, so the build does not use them. `PIPE_INTERVAL` = 4 failed to fit on two of four seeds, and a register after every adder needed 2086 LABs.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../multi_adder/README.md#ports) for the pin functions.
