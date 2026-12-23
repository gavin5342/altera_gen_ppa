# PULSE CNT — MAX V 5M2210 build
Quartus Prime Lite build of [`pulse_cnt`](../../pulse_cnt/) for the largest MAX V device. The functional specification, RTL, testbench and simulation are in [`pulse_cnt/`](../../pulse_cnt/); this directory holds only the Quartus scripts.

## Target device and parameters
5M2210ZF256C4N with `WIDTH` = 15, `NUM_CHANNELS` = 50 (set in `synth/create_project.tcl`): 50 independent 15-bit channels read in parallel over a shared `cs_n`. Uses 1950 of 2210 LEs (88%), 209 of 221 LABs and 102 of 203 I/O pins; Fmax is about 56 MHz.

Each channel takes 39 LEs. Trial fits: 45 channels use 79% of the LEs, 55 channels use 97% but Fmax falls to about 53 MHz, leaving little margin at 50 MHz. A single wide counter was rejected: `WIDTH` = 880 fills 93% of the LEs but its carry chain limits Fmax to about 15 MHz.

## Build
`synth/build.sh` needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

It creates the Quartus project `pulse_cnt_5m2210` in `synth/gen/` from `synth/create_project.tcl`, runs a full compile, timing analysis and the Power Analyzer (typical device, Tj = 70 °C, default 12.5% input toggle rate; report in `synth/gen/output_files/pulse_cnt_5m2210.pow.summary`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. The programming file is `synth/gen/output_files/pulse_cnt_5m2210.pof`.

Everything under `gen/` is generated and not tracked. `synth/create_project.tcl` is the tracked source for the `.qsf`; back-annotated pin locations go there.

The SPI input/output delays in `synth/pulse_cnt.sdc` are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into the `.qsf` later. See [Ports](../../pulse_cnt/README.md#ports) for the pin functions.
