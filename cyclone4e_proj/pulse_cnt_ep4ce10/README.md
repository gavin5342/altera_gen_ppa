# PULSE CNT — Cyclone IV E EP4CE10 build
Quartus Prime Lite build of [`pulse_cnt`](../../pulse_cnt/) for the smallest Cyclone IV E device in this study. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the build settings.

## Target device and parameters
EP4CE10U14I7 with `WIDTH` = 15, `NUM_CHANNELS` = 85 (set in `synth/build.tcl`): 85 independent 15-bit channels read in parallel over a shared `cs_n`. The requested EP4CE10U14C6N is not in Quartus Prime Lite 25.1std; EP4CE10U14I7 is the fastest grade available for the same die and package. Uses 3240 of 10,320 LEs (31%) and 172 of 180 I/O pins. `sys_clk` is 200 MHz, 0.8 × the practical Fmax: a 400 MHz trial fit reached 265.8 MHz unrestricted, restricted to 250.0 MHz by the 250 MHz toggle rate of the 3.3-V LVCMOS clock pin. An LVDS `sys_clk` does not fit, as its pin pair leaves one `pulse_in` unplaced. The 200 MHz fit reports an Fmax of 223.8 MHz.

Each channel needs two pins (`pulse_in` and `miso`), so the pins limit the build to 85 channels long before the logic is full.

## Build
From the repository root run `synth/build.sh cyclone4e_proj/pulse_cnt_ep4ce10`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `pulse_cnt_ep4ce10` in `synth/gen/`, compiles it with the clock at 200 MHz (`fit_clock_mhz`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer twice, with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/pulse_cnt_ep4ce10.fmax.pow.summary`) and at the fit clock (report `synth/gen/output_files/pulse_cnt_ep4ce10.pow.summary`). Toggle rates are vectorless, with every input toggling on 12.5% of the clocks, the Quartus default ([`pulse_cnt_power.tcl`](../../synth/pulse_cnt_power.tcl)), as no pulse or SPI read rate has been specified. The programming file is `synth/gen/output_files/pulse_cnt_ep4ce10.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The SPI input/output delays in [`pulse_cnt.sdc`](../../synth/pulse_cnt.sdc) are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen. The SPI I/O paths are false paths, so slack and Fmax cover the core logic only; I/O timing is a separate task.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
