# PULSE CNT — MAX V 5M40 build
Quartus Prime Lite build of [`pulse_cnt`](../../pulse_cnt/) for the smallest MAX V device. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the build settings.

## Target device and parameters
5M40ZM64C4N with `WIDTH` = 15, `NUM_CHANNELS` = 1 (set in `synth/build.tcl`). Uses 39 of 40 LEs.

## Build
From the repository root run `synth/build.sh maxv_proj/pulse_cnt_5m40`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `pulse_cnt_5m40` in `synth/gen/`, compiles it with the clock at 50 MHz, and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer twice, with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/pulse_cnt_5m40.fmax.pow.summary`) and at 50 MHz (report `synth/gen/output_files/pulse_cnt_5m40.pow.summary`). `pulse_cnt` has no power testbench, so toggle rates are vectorless from the Quartus default 12.5% input toggle rate. The programming file is `synth/gen/output_files/pulse_cnt_5m40.pof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The SPI input/output delays in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc) are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
