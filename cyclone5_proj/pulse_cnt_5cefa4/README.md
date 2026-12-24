# PULSE CNT — Cyclone V 5CEFA4 build
Quartus Prime Lite build of [`pulse_cnt`](../../pulse_cnt/) for the smallest Cyclone V device in this study. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the build settings.

## Target device and parameters
5CEFA4M13C6 with `WIDTH` = 15, `NUM_CHANNELS` = 64 (set in `synth/build.tcl`): 64 independent 15-bit channels read in parallel over a shared `cs_n`. Uses 1225 of 18,480 ALMs (7%) and 130 of 223 I/O pins. `sys_clk` is 294 MHz, 0.8 × the practical Fmax: a 400 MHz trial fit reached 367.7 MHz. The 294 MHz fit reports an Fmax of 339.0 MHz.

The channel count of 64 was set by timing, not pins: it was the largest trial that met the placeholder SPI I/O budget in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc). The SPI I/O paths are now false paths, so the build could be resized to the pin limit.

## Build
From the repository root run `synth/build.sh cyclone5_proj/pulse_cnt_5cefa4`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `pulse_cnt_5cefa4` in `synth/gen/`, compiles it with the clock at 294 MHz (`fit_clock_mhz`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer twice, with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/pulse_cnt_5cefa4.fmax.pow.summary`) and at the fit clock (report `synth/gen/output_files/pulse_cnt_5cefa4.pow.summary`). Toggle rates are vectorless, with every input toggling on 12.5% of the clocks, the Quartus default ([`pulse_cnt_power.tcl`](../../synth/pulse_cnt_power.tcl)), as no pulse or SPI read rate has been specified. The programming file is `synth/gen/output_files/pulse_cnt_5cefa4.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The SPI input/output delays in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc) are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen. The SPI I/O paths are false paths, so slack and Fmax cover the core logic only; I/O timing is a separate task.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
