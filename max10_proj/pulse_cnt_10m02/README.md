# PULSE CNT — MAX 10 10M02 build
Quartus Prime Lite build of [`pulse_cnt`](../../pulse_cnt/) for the smallest MAX 10 device in this study. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the build settings.

## Target device and parameters
10M02DCV36C7G with `WIDTH` = 15, `NUM_CHANNELS` = 8 (set in `synth/build.tcl`): 8 independent 15-bit channels read in parallel over a shared `cs_n`. The requested 10M02DCV36C6G is not in Quartus Prime Lite 25.1std; 10M02DCV36C7G is the fastest grade available for the same die and package. Uses 309 of 2304 LEs (13%) and 18 of 27 I/O pins; Fmax is 53.7 MHz.

Each channel needs two pins (`pulse_in` and `miso`), so the 19 free 3.3-V general-purpose pins limit the build to 8 channels.

## Build
From the repository root run `synth/build.sh max10_proj/pulse_cnt_10m02`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `pulse_cnt_10m02` in `synth/gen/`, compiles it with the clock at 50 MHz, and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer twice, with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/pulse_cnt_10m02.fmax.pow.summary`) and at 50 MHz (report `synth/gen/output_files/pulse_cnt_10m02.pow.summary`). `pulse_cnt` has no power testbench, so toggle rates are vectorless from the Quartus default 12.5% input toggle rate. The programming file is `synth/gen/output_files/pulse_cnt_10m02.sof` (`.pof` for the configuration flash).

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The SPI input/output delays in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc) are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
