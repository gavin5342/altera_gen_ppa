# PULSE CNT — Agilex 3 A3CY065 build
Quartus Prime Pro build of [`pulse_cnt`](../../pulse_cnt/) for the smallest Agilex 3 device in this study. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the build settings.

## Target device and parameters
A3CY065BM12AE6S with `WIDTH` = 15, `NUM_CHANNELS` = 79 (set in `synth/build.tcl`): 79 independent 15-bit channels read in parallel over a shared `cs_n`. The requested A3CW065BM12AE6S does not exist (the A3C065 die is offered only as Y or Z, and the M12A package has no HPS); A3CY065BM12AE6S is the same die, package and speed grade without the HPS. Uses 1596 of 23,400 ALMs (7%) and all 160 HVIO pins. `sys_clk` is 331 MHz, 0.8 × the practical Fmax: an 800 MHz trial fit reached 414.94 MHz restricted (607.2 MHz unrestricted). The 331 MHz fit reports 414.94 MHz restricted, 521.7 MHz unrestricted.

The restriction is the minimum period of the core registers at this speed grade (2.41 ns, reported for every register), not the `sys_clk` pin, so a true differential clock would not raise it.

Each channel needs two pins (`pulse_in` and `miso`). Single-ended 1.8 V I/O is available only on the 160 HVIO pins (the 96 HSIO pins are 1.0-1.2 V), so the pins limit the build to 79 channels long before the logic is full.

## Build
From the repository root run `source setup_env_pro.sh`, then `synth/build.sh agilex3_proj/pulse_cnt_a3cy065`. Agilex 3 needs Quartus Prime Pro, so `QUARTUS_ROOTDIR` must point at the Pro install; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `pulse_cnt_a3cy065` in `synth/gen/`, compiles it with the clock at 331 MHz (`fit_clock_mhz`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer twice, with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/pulse_cnt_a3cy065.fmax.pow.summary`) and at the fit clock (report `synth/gen/output_files/pulse_cnt_a3cy065.pow.summary`). Quartus Prime Pro 26.3 has no vectorless estimation for Agilex 3 (warning 215012), so input toggle rates do not propagate into the design: every internal node takes the default toggle rate of 12.5% (see [`agilex3_proj/AGENTS.md`](../AGENTS.md)). The programming file is `synth/gen/output_files/pulse_cnt_a3cy065.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The SPI input/output delays in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc) are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen. The SPI I/O paths are false paths, so slack and Fmax cover the core logic only; I/O timing is a separate task.

## Pins
All pins use the 1.8-V LVCMOS I/O standard, set for Agilex 3 by [`create_project.tcl`](../../synth/create_project.tcl). The Fitter fills the eight HVIO banks 6A-6H, all at 1.8 V VCCIO. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
