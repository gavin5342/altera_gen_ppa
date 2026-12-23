# PULSE CNT — Cyclone V 5CEFA9 build
Quartus Prime Lite build of [`pulse_cnt`](../../pulse_cnt/) for the largest Cyclone V device in this study. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the build settings.

## Target device and parameters
5CEFA9U19C7 with `WIDTH` = 15, `NUM_CHANNELS` = 64 (set in `synth/build.tcl`): 64 independent 15-bit channels read in parallel over a shared `cs_n`. The requested 5CEFA9U19C6N is not in Quartus Prime Lite 25.1std; 5CEFA9U19C7 is the fastest grade available for the same die and package. Uses 1241 of 113,560 ALMs (1%) and 130 of 240 I/O pins.

**This build fails timing** (worst setup slack −1.32 ns, hold −0.15 ns, slow 85 °C corner). The failing path is `cs_n` to `miso` against the placeholder SPI I/O budget in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc), which this C7 part cannot meet. Fewer channels do not fix it: 48 channels fail by 2.78 ns and 32 channels by 0.97 ns. The budget needs to be set from a real SPI master before this build can pass.

## Build
From the repository root run `synth/build.sh cyclone5_proj/pulse_cnt_5cefa9`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `pulse_cnt_5cefa9` in `synth/gen/`, compiles it with the clock at 50 MHz, and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer twice, with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/pulse_cnt_5cefa9.fmax.pow.summary`) and at 50 MHz (report `synth/gen/output_files/pulse_cnt_5cefa9.pow.summary`). `pulse_cnt` has no power testbench, so toggle rates are vectorless from the Quartus default 12.5% input toggle rate. The programming file is `synth/gen/output_files/pulse_cnt_5cefa9.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The SPI input/output delays in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc) are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
