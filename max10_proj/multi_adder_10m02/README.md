# MULTI ADDER — MAX 10 10M02 build
Quartus Prime Lite build of [`multi_adder`](../../multi_adder/) for the smallest MAX 10 device in this study. The functional specification, RTL, testbench and simulation are in [`multi_adder/`](../../multi_adder/); this directory holds only the build settings.

## Target device and parameters
10M02DCV36C7G with `WIDTH` = 8, `NUM_ADDERS` = 285, `NUM_OUTPUTS` = 10 (set in `synth/build.tcl`). The requested 10M02DCV36C6G is not in Quartus Prime Lite 25.1std; 10M02DCV36C7G is the fastest grade available for the same die and package. This uses 2289 of 2304 LEs (99%): 285 × 8 for the adders plus 8 registers for V(n-1).

The Fitter packs two 8-bit adders into each 16-LE LAB, so the 144 LABs hold at most 288 adders. The 36-ball package has 27 user I/O, but only 19 are free 3.3-V general-purpose pins after `sys_clk` and the 8 `data_i` pins, so only the last 10 adders drive pins.

The embedded RAM and DSP blocks are not used.

## Build
From the repository root run `synth/build.sh max10_proj/multi_adder_10m02`. It needs `QUARTUS_ROOTDIR`, plus `QUESTA_ROOTDIR` and `SALT_LICENSE_SERVER` for `--power-sim`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`multi_adder.sdc`](../../synth/multi_adder.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `multi_adder_10m02` in `synth/gen/`, compiles it with the clock at 310 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/multi_adder_10m02.fmax.pow.summary`), at the device's practical Fmax (`synth/gen/output_files/multi_adder_10m02.practical.pow.summary`; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`synth/gen/output_files/multi_adder_10m02.f50.pow.summary`, `.f100.pow.summary`) and at the fit clock (report `synth/gen/output_files/multi_adder_10m02.pow.summary`). Toggle rates are vectorless, with every input toggling on 50% of the clocks to match random `data_i` ([`multi_adder_power.tcl`](../../synth/multi_adder_power.tcl)). With `synth/build.sh --power-sim` each run instead takes every toggle rate from a zero-delay gate-level simulation of the fitted netlist (Quartus Lite writes no SDF timing for this family, so carry-chain glitches are filtered rather than simulated; see [results](../../docs/results.md)) at that clock, driven with 1000 clocks of random `data_i` by [`multi_adder_power_tb.sv`](../../multi_adder/tb/multi_adder_power_tb.sv); see [Power estimation method](../../docs/results.md#power-estimation-method) for how the two compare. The programming file is `synth/gen/output_files/multi_adder_10m02.sof` (`.pof` for the configuration flash).

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

`data_i` and `msb_o` are false paths in [`multi_adder.sdc`](../../synth/multi_adder.sdc): they only feed and observe the adders in this benchmark, so Fmax is set by the register-to-register adder paths: 340.72 MHz at the slowest corner.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 350 MHz reached 329.4 MHz, so `fit_clock_mhz` is set to 310 MHz, which the build meets with no negative slack. With a 3.3-V LVCMOS `sys_clk` pin, Fmax was restricted to that pin's 250 MHz toggle rate, so `sys_clk` is an LVDS input (set in `synth/build.tcl`).

## Pins
All pins use the 3.3-V LVCMOS I/O standard, except `sys_clk`, which is an LVDS pair (`sys_clk` and `sys_clk(n)`) in bank 2. In this 36-ball package banks 1A, 1B, 2 and 8 share one VCCIO supply, which the LVDS input sets to 2.5 V. Quartus places only `data_i` inputs in banks 1B and 8 and moves every output to the 3.3-V banks 3 and 6; check that the board's 3.3-V `data_i` drivers are acceptable on 2.5-V VCCIO before using this pinout. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../multi_adder/README.md#ports) for the pin functions.
