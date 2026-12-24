# PULSE CNT — MAX V 5M2210 build
Quartus Prime Lite build of [`pulse_cnt`](../../pulse_cnt/) for the largest MAX V device. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the build settings.

## Target device and parameters
5M2210ZF256C4N with `WIDTH` = 15, `NUM_CHANNELS` = 50 (set in `synth/build.tcl`): 50 independent 15-bit channels read in parallel over a shared `cs_n`. Uses 1950 of 2210 LEs (88%), 209 of 221 LABs and 102 of 203 I/O pins. `sys_clk` is 118 MHz, 0.8 × the practical Fmax: a 250 MHz trial fit reached 148.6 MHz. The 118 MHz fit reports an Fmax of 138.3 MHz.

Each channel takes 39 LEs. Trial fits (made while the SPI I/O paths were still timed, which limited Fmax): 45 channels use 79% of the LEs, 55 channels use 97% but Fmax falls to about 53 MHz, leaving little margin at 50 MHz. A single wide counter was rejected: `WIDTH` = 880 fills 93% of the LEs but its carry chain limits Fmax to about 15 MHz.

## Build
From the repository root run `synth/build.sh maxv_proj/pulse_cnt_5m2210`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `pulse_cnt_5m2210` in `synth/gen/`, compiles it with the clock at 118 MHz (`fit_clock_mhz`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer twice, with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/pulse_cnt_5m2210.fmax.pow.summary`) and at the fit clock (report `synth/gen/output_files/pulse_cnt_5m2210.pow.summary`). Toggle rates are vectorless, with every input toggling on 12.5% of the clocks, the Quartus default ([`pulse_cnt_power.tcl`](../../synth/pulse_cnt_power.tcl)), as no pulse or SPI read rate has been specified. The programming file is `synth/gen/output_files/pulse_cnt_5m2210.pof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The SPI input/output delays in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc) are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen. The SPI I/O paths are false paths, so slack and Fmax cover the core logic only; I/O timing is a separate task.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
