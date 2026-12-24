# PULSE CNT — Cyclone 10 GX 10CX220 build
Quartus Prime Pro build of [`pulse_cnt`](../../pulse_cnt/) for the Cyclone 10 GX device in this study. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the build settings.

## Target device and parameters
10CX220YU484E6G with `WIDTH` = 15, `NUM_CHANNELS` = 92 (set in `synth/build.tcl`): 92 independent 15-bit channels read in parallel over a shared `cs_n`. The ordering code is 10CX220YU19E6G; Quartus names the same part 10CX220YU484E6G. Uses 1810 of 80,330 ALMs (2%) and 186 of the 188 user I/O pin locations. `sys_clk` is 508 MHz, 0.8 × the practical Fmax: an 850 MHz trial fit reached 636.1 MHz, with no restriction. The 508 MHz fit reports an Fmax of 612.4 MHz.

Each channel needs two pins (`pulse_in` and `miso`), so the pins limit the build to 92 channels long before the logic is full: 93 channels would need 189 pins, and the Fitter reports only 188 user I/O locations.

## Build
From the repository root run `source setup_env_pro.sh`, then `synth/build.sh cyclone10gx_proj/pulse_cnt_10cx220`. Cyclone 10 GX needs Quartus Prime Pro, so `QUARTUS_ROOTDIR` must point at the Pro install; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `pulse_cnt_10cx220` in `synth/gen/`, compiles it with the clock at 508 MHz (`fit_clock_mhz`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer twice, with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/pulse_cnt_10cx220.fmax.pow.summary`) and at the fit clock (report `synth/gen/output_files/pulse_cnt_10cx220.pow.summary`). `pulse_cnt` has no power testbench, so toggle rates are vectorless from the Quartus default 12.5% input toggle rate. The programming file is `synth/gen/output_files/pulse_cnt_10cx220.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The SPI input/output delays in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc) are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen. The SPI I/O paths are false paths, so slack and Fmax cover the core logic only; I/O timing is a separate task.

## Pins
All pins use the 1.8 V I/O standard, set for Cyclone 10 GX by [`create_project.tcl`](../../synth/create_project.tcl). The Fitter places them in banks 2A, 2J, 2K and 2L, all at 1.8 V VCCIO. `sys_clk` stays a 1.8 V single-ended pin because it does not restrict Fmax. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
