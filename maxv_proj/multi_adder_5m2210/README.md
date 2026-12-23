# MULTI ADDER — MAX V 5M2210 build
Quartus Prime Lite build of [`multi_adder`](../../multi_adder/) for the largest MAX V device. The functional specification, RTL, testbench and simulation are in [`multi_adder/`](../../multi_adder/); this directory holds only the Quartus scripts.

## Target device and parameters
5M2210ZF256C4N with `WIDTH` = 8, `NUM_ADDERS` = 221, `NUM_OUTPUTS` = 16 (set in `synth/create_project.tcl`). This uses 1776 of 2210 LEs (80%) and all 221 LABs: 221 × 8 for the adders plus 8 registers for V(n-1). Fmax is about 76 MHz.

221 is the maximum number of 8-bit adders: the Fitter places each in its own 10-LE LAB, and the device has 221 LABs (245 adders failed with "requires 245 LABs"). Filling more LEs would need wider adders, which would no longer be INT8 adds.

Only the last 16 adders drive pins: the device has 203 I/O pins, fewer than one per adder. Every adder feeds the next, so all 221 stay in the design.

## Build
`synth/build.sh` needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

It creates the Quartus project `multi_adder_5m2210` in `synth/gen/` from `synth/create_project.tcl`, runs a full compile, timing analysis and the Power Analyzer (typical device, Tj = 70 °C, 50% input toggle rate for random `data_i`; report in `synth/gen/output_files/multi_adder_5m2210.pow.summary`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. The programming file is `synth/gen/output_files/multi_adder_5m2210.pof`.

Everything under `gen/` is generated and not tracked. `synth/create_project.tcl` is the tracked source for the `.qsf`; back-annotated pin locations go there.

The I/O delays in `synth/multi_adder.sdc` are placeholders (5 ns source clock-to-out, 5 ns sink setup, 0 ns hold) until the devices driving `data_i` and reading `msb_o` are chosen.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into the `.qsf` later. See [Ports](../../multi_adder/README.md#ports) for the pin functions.
