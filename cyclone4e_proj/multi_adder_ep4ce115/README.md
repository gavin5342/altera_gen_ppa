# MULTI ADDER — Cyclone IV E EP4CE115 build
Quartus Prime Lite build of [`multi_adder`](../../multi_adder/) for the largest Cyclone IV E device in this study. The functional specification, RTL, testbench and simulation are in [`multi_adder/`](../../multi_adder/); this directory holds only the build settings.

## Target device and parameters
EP4CE115F23C7 with `WIDTH` = 8, `NUM_ADDERS` = 14300, `NUM_OUTPUTS` = 16 (set in `synth/build.tcl`). The requested EP4CE115F23C6N is not in Quartus Prime Lite 25.1std; EP4CE115F23C7 is the fastest grade available for the same die and package. This uses 114,410 of 114,480 LEs (100%): 14,300 × 8 for the adders, 8 registers for V(n-1) and routing LEs.

The Fitter packs two 8-bit adders into each 16-LE LAB, so the 7155 LABs hold at most 14,310 adders. Only the last 16 adders drive pins.

The embedded RAM and DSP blocks are not used.

## Build
From the repository root run `synth/build.sh cyclone4e_proj/multi_adder_ep4ce115`. It needs `QUARTUS_ROOTDIR`, plus `QUESTA_ROOTDIR` and `SALT_LICENSE_SERVER` for `--power-sim`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`multi_adder.sdc`](../../synth/multi_adder.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `multi_adder_ep4ce115` in `synth/gen/`, compiles it with the clock at 280 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/multi_adder_ep4ce115.fmax.pow.summary`), at the device's practical Fmax (`synth/gen/output_files/multi_adder_ep4ce115.practical.pow.summary`; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`synth/gen/output_files/multi_adder_ep4ce115.f50.pow.summary`, `.f100.pow.summary`) and at the fit clock (report `synth/gen/output_files/multi_adder_ep4ce115.pow.summary`). Toggle rates are vectorless, with every input toggling on 50% of the clocks to match random `data_i` ([`multi_adder_power.tcl`](../../synth/multi_adder_power.tcl)). With `synth/build.sh --power-sim` each run instead takes every toggle rate from a gate-level timing simulation of the fitted netlist at that clock, driven with 200 clocks of random `data_i` by [`multi_adder_power_tb.sv`](../../multi_adder/tb/multi_adder_power_tb.sv) (`power_sim_cycles` in `synth/build.tcl`, to keep simulation time down); see [Power estimation method](../../docs/results.md#power-estimation-method) for how the two compare. The programming file is `synth/gen/output_files/multi_adder_ep4ce115.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

`data_i` and `msb_o` are false paths in [`multi_adder.sdc`](../../synth/multi_adder.sdc): they only feed and observe the adders in this benchmark, so Fmax is set by the register-to-register adder paths: 312.5 MHz at the slowest corner.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 350 MHz reached 293.8 MHz, so `fit_clock_mhz` is set to 280 MHz, which the build meets with no negative slack. With a 3.3-V LVCMOS `sys_clk` pin, Fmax was restricted to that pin's 250 MHz toggle rate, so `sys_clk` is an LVDS input (set in `synth/build.tcl`).

## Pins
All pins use the 3.3-V LVCMOS I/O standard, except `sys_clk`, which is an LVDS pair (`sys_clk` and `sys_clk(n)`) in a 2.5-V VCCIO bank. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../multi_adder/README.md#ports) for the pin functions.
