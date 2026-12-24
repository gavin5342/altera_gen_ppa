# PULSE CNT — Agilex 5 A5EC013 build
Quartus Prime Pro build of [`pulse_cnt`](../../pulse_cnt/) for the larger Agilex 5 E-Series group B device in this study. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the build settings.

## Target device and parameters
A5EC013BM16AE4S with `WIDTH` = 15, `NUM_CHANNELS` = 19 (set in `synth/build.tcl`): 19 independent 15-bit channels read in parallel over a shared `cs_n`. Uses 388 of 46,800 ALMs (< 1%) and all 40 HVIO pins. `sys_clk` is 495 MHz, 0.8 × the practical Fmax: an 800 MHz trial fit reached 619.58 MHz restricted (619.58 MHz unrestricted). The 495 MHz fit reports 573.72 MHz, restricted and unrestricted.

Each channel needs two pins (`pulse_in` and `miso`). Single-ended 1.8 V I/O is available only on HVIO pins, and the M16A package has just 40 of them, so this larger device holds fewer channels than the A5EA007. The requested A5EA013BM16AE4S does not exist (see [`agilex5_proj/AGENTS.md`](../AGENTS.md)); the A5EC013BM16AE4S is the same die, package and speed grade with transceivers and cryptographic services, which are not used.

## Build
From the repository root run `source setup_env_pro.sh`, then `synth/build.sh agilex5_proj/pulse_cnt_a5ec013`. Agilex 5 needs Quartus Prime Pro, so `QUARTUS_ROOTDIR` must point at the Pro install; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `pulse_cnt_a5ec013` in `synth/gen/`, compiles it with the clock at 495 MHz (`fit_clock_mhz`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer twice, with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/pulse_cnt_a5ec013.fmax.pow.summary`: 0.957 W) and at the fit clock (report `synth/gen/output_files/pulse_cnt_a5ec013.pow.summary`: 0.949 W). Quartus Prime Pro 26.3 has no vectorless estimation for Agilex 5 ("Use vectorless estimation" is Off in the power report), so input toggle rates do not propagate into the design: every internal node takes the default toggle rate of 12.5% (see [`agilex5_proj/AGENTS.md`](../AGENTS.md)). The programming file is `synth/gen/output_files/pulse_cnt_a5ec013.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The SPI input/output delays in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc) are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen. The SPI I/O paths are false paths, so slack and Fmax cover the core logic only; I/O timing is a separate task.

## Pins
All pins use the 1.8-V LVCMOS I/O standard, set for Agilex 5 by [`create_project.tcl`](../../synth/create_project.tcl). The Fitter fills the two HVIO banks 5A and 5B, at 1.8 V VCCIO. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
