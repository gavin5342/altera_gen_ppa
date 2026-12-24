# AGENTS.md — `maxv_proj/`

## Overview

Quartus builds of the family-independent designs (`../<design>/`) for the **Altera MAX V** CPLD/FPGA family. Each build directory `maxv_proj/<design>_<device>/` (e.g. `pulse_cnt_5m40`, `multi_adder_5m2210`) holds only `README.md` and `synth/build.tcl`; the build flow is shared in `../synth/`, and RTL, testbenches and simulation stay in `../<design>/`. Do not copy or fork RTL into this directory; if MAX V needs different behaviour, parameterize the design.
Inherits all rules from the repository root `AGENTS.md`.

## Device & Pins

- Devices: **5M40ZM64C4N** (40 LEs, 4 LABs, 30 I/O) builds are suffixed `_5m40`; **5M2210ZF256C4N** (2210 LEs, 221 LABs, 203 I/O) builds are suffixed `_5m2210`.
- Each build sets its device and the design's parameters explicitly in `synth/build.tcl`, and its Quartus project is named after the build directory so reports from different builds never share a name.
- Size large-device builds to use 80-100% of the LEs and record the trial fits in the build's `README.md`. `pulse_cnt` builds are clocked at 0.8 × the practical Fmax (see the root `AGENTS.md`); `multi_adder` builds are fitted for speed as set out in the root `AGENTS.md` (`fit_clock_mhz` just below the Fmax of an over-constrained trial fit; fewer adders if utilization limits Fmax).
- **Pin locations** are left unassigned so Quartus chooses them. Do not add `set_location_assignment` lines until the chosen pins are back-annotated. Every pin is 3.3-V LVCMOS through the device-wide default I/O standard in `../synth/create_project.tcl`.
- Power Analyzer settings are shared in `../synth/create_project.tcl`: typical device, Tj = 70 °C. Power is vectorless only, at the input toggle rate set in `../synth/<design>_power.tcl`; do not use `--power-sim` (see root `AGENTS.md`). State that rate in the build's `README.md`.

## Tools

- **Quartus:** Quartus Prime Lite Edition 25.1std.0 (Build 1129). MAX V is not supported by Quartus Prime Pro; do not use Pro-only files, flows, or settings. As a Lite project, only the `search*` tools of `quartus-mcp` may be used (see root `AGENTS.md`).
- Quartus Lite/Standard supports only a subset of SystemVerilog 2012. Keep synthesizable RTL to plain constructs (`logic`, `always_ff`, `always_comb`, `localparam`, `typedef enum`); avoid interfaces, packages, and other features unless a Lite compile has confirmed they work. Generate loops need the `generate`/`endgenerate` keywords and a `genvar` declared before the loop; Lite rejects `for (genvar i = ...)` and loops without `generate`, although Questa accepts both.
- The required skills below were verified against Quartus Prime Pro on Agilex 5. Their methods apply here, but specific message and Design Assistant rule IDs may differ in Quartus Lite; check the Lite compile reports rather than assuming the Pro IDs.

## Required Skills

When working in this directory, read and follow these project skills:

- **Project Creation (`altera-git`):** `skills/QuartusIQ-skills/project-creation/altera-git/SKILL.md`
  - Follow its rules for `.gitignore`, deciding what Quartus/source files to track vs. ignore, and keeping the project reproducible from a clean clone.
- **Design Closure (`quartus-sdc`):** `skills/QuartusIQ-skills/design-closure/quartus-sdc/SKILL.md`
  - Follow its rules for writing `.sdc` timing constraints, registering them in the `.qsf`, and verifying in compile logs that constraints actually bind (zero unmatched/ignored constraints) before reporting timing/PPA results.
