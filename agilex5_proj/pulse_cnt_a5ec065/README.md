# PULSE CNT — Agilex 5 A5EC065 build
Quartus Prime Pro build of [`pulse_cnt`](../../pulse_cnt/) for the Agilex 5 E-Series group A device in this study, the largest die at the fastest speed grade. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the build settings.

## Target device and parameters
A5EC065AB23AE1V with `WIDTH` = 15, `NUM_CHANNELS` = 59 (set in `synth/build.tcl`): 59 independent 15-bit channels read in parallel over a shared `cs_n`. Uses 1,212 of 222,400 ALMs (< 1%) and all 120 HVIO pins. `sys_clk` is 552 MHz, 0.8 × the practical Fmax: an 800 MHz trial fit reached 690.61 MHz restricted (809.72 MHz unrestricted). The 552 MHz fit reports 693.48 MHz restricted, 749.63 MHz unrestricted.

The restriction is the minimum pulse width of the core registers (5,082 failing endpoints in the trial, across the core registers), not the `sys_clk` pin, so a true differential clock would not raise it.

Each channel needs two pins (`pulse_in` and `miso`). Single-ended 1.8 V I/O is available only on HVIO pins, and the B23A package has 120 of them. The requested A5EA013AM16AE1S does not exist (see [`agilex5_proj/AGENTS.md`](../AGENTS.md)); speed grade 1 is offered only on the larger group A dies, as SmartVID parts.

## Build
From the repository root run `source setup_env_pro.sh`, then `synth/build.sh agilex5_proj/pulse_cnt_a5ec065`. Agilex 5 needs Quartus Prime Pro, so `QUARTUS_ROOTDIR` must point at the Pro install; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `pulse_cnt_a5ec065` in `synth/gen/`, compiles it with the clock at 552 MHz (`fit_clock_mhz`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer twice, with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/pulse_cnt_a5ec065.fmax.pow.summary`: 2.503 W) and at the fit clock (report `synth/gen/output_files/pulse_cnt_a5ec065.pow.summary`: 2.453 W). Both include the SmartVID savings the Power Analyzer reports for this `V` part (about 0.19 W). Quartus Prime Pro 26.3 has no vectorless estimation for Agilex 5 ("Use vectorless estimation" is Off in the power report), so input toggle rates do not propagate into the design: every internal node takes the default toggle rate of 12.5% (see [`agilex5_proj/AGENTS.md`](../AGENTS.md)). The programming file is `synth/gen/output_files/pulse_cnt_a5ec065.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The SPI input/output delays in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc) are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen. The SPI I/O paths are false paths, so slack and Fmax cover the core logic only; I/O timing is a separate task.

## Pins
All pins use the 1.8-V LVCMOS I/O standard, set for Agilex 5 by [`create_project.tcl`](../../synth/create_project.tcl). The Fitter fills the six HVIO banks 5A, 5B and 6A-6D, at 1.8 V VCCIO. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
