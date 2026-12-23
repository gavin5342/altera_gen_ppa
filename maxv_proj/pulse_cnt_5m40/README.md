# PULSE CNT — MAX V 5M40 build
Quartus Prime Lite build of [`pulse_cnt`](../../pulse_cnt/) for the smallest MAX V device. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the Quartus scripts.

## Target device and parameters
5M40ZM64C4N with `WIDTH` = 15, `NUM_CHANNELS` = 1 (set in `synth/create_project.tcl`). Uses 39 of 40 LEs.

## Build
`synth/build.sh` needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

It creates the Quartus project `pulse_cnt_5m40` in `synth/gen/` from `synth/create_project.tcl`, runs a full compile, timing analysis and the Power Analyzer (typical device, Tj = 70 °C, default 12.5% input toggle rate; report in `synth/gen/output_files/pulse_cnt_5m40.pow.summary`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. The programming file is `synth/gen/output_files/pulse_cnt_5m40.pof`.

Everything under `gen/` is generated and not tracked. `synth/create_project.tcl` is the tracked source for the `.qsf`; back-annotated pin locations go there.

The SPI input/output delays in `synth/pulse_cnt.sdc` are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into the `.qsf` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
