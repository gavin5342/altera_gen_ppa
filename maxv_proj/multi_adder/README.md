# MULTI ADDER — MAX V build
Quartus Prime Lite build of [`multi_adder`](../../multi_adder/) for MAX V. The functional specification, RTL, testbench and simulation are in [`multi_adder/`](../../multi_adder/); this directory holds only the Quartus scripts.

## Target device
5M40ZM64C4N, built with the defaults `WIDTH` = 8, `NUM_ADDERS` = 4. This uses all 40 LEs: 4 × 8 for the adders plus 8 registers for V(n-1).

Trial fits on the 5M40Z with 4 adders: `WIDTH` = 10 needs 50 LEs with this structure (60 with a registered input), and `WIDTH` = 8 with a registered input needs 48, so none of those fit.

## Build
`synth/build.sh` needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

It creates the Quartus project in `synth/gen/` from `synth/create_project.tcl`, runs a full compile, timing analysis and the Power Analyzer (typical device, Tj = 70 °C, 50% input toggle rate for random `data_i`; report in `synth/gen/output_files/multi_adder.pow.summary`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. The programming file is `synth/gen/output_files/multi_adder.pof`.

Everything under `gen/` is generated and not tracked. `synth/create_project.tcl` is the tracked source for the `.qsf`; back-annotated pin locations go there.

The I/O delays in `synth/multi_adder.sdc` are placeholders (5 ns source clock-to-out, 5 ns sink setup, 0 ns hold) until the devices driving `data_i` and reading `msb_o` are chosen.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into the `.qsf` later. See [Ports](../../multi_adder/README.md#ports) for the pin functions.
