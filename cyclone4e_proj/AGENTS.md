# AGENTS.md — `cyclone4e_proj/`

## Overview

Quartus builds of the family-independent designs (`../<design>/`) for the **Altera Cyclone IV E** FPGA family. Each build directory `cyclone4e_proj/<design>_<device>/` holds only `README.md` and `synth/build.tcl`; the build flow is shared in `../synth/`, and RTL, testbenches and simulation stay in `../<design>/`. Do not copy or fork RTL into this directory; if Cyclone IV E needs different behaviour, parameterize the design.
Inherits all rules from the repository root `AGENTS.md`.

## Device & Pins

- Devices: **EP4CE10U14I7** (10,320 LEs, 645 LABs, 180 user I/O) builds are suffixed `_ep4ce10`; **EP4CE115F23C7** (114,480 LEs, 7155 LABs, 281 user I/O) builds are suffixed `_ep4ce115`. The requested C6 parts (EP4CE10U14C6N, EP4CE115F23C6N) are not in Quartus Prime Lite 25.1std; these are the fastest available grades of the same die and package.
- Each build sets its device and the design's parameters explicitly in `synth/build.tcl`, and its Quartus project is named after the build directory so reports from different builds never share a name.
- Size `multi_adder` builds to use 80-100% of the logic, fitted for speed as set out in the root `AGENTS.md` (`fit_clock_mhz` just below the Fmax of an over-constrained trial fit; fewer adders if utilization limits Fmax); the embedded RAM and DSP blocks are left unused. `pulse_cnt` builds on these devices run out of I/O pins long before logic, so size them to the largest channel count that fits the pins and meets timing. Record the sizing in the build's `README.md`.
- Size `fir` builds (INT8) to about 80% of the 9-bit embedded multipliers, M9Ks and LEs, fitted for speed the same way; see `../fir/AGENTS.md` and the build READMEs.
- **Pin locations** are left unassigned so Quartus chooses them. Do not add `set_location_assignment` lines until the chosen pins are back-annotated. Every pin is 3.3-V LVCMOS through the device-wide default I/O standard in `../synth/create_project.tcl`.
- Power Analyzer settings are shared in `../synth/create_project.tcl`: typical device, Tj = 70 °C. Power is vectorless only, at the input toggle rate set in `../synth/<design>_power.tcl`; do not use `--power-sim` (see root `AGENTS.md`). State that rate in the build's `README.md`.

## Tools

- **Quartus:** Quartus Prime Lite Edition 25.1std.0 (Build 1129). Cyclone IV E is not supported by Quartus Prime Pro; do not use Pro-only files, flows, or settings. As a Lite project, only the `search*` tools of `quartus-mcp` may be used (see root `AGENTS.md`).
- Quartus Lite/Standard supports only a subset of SystemVerilog 2012. Keep synthesizable RTL to plain constructs (`logic`, `always_ff`, `always_comb`, `localparam`, `typedef enum`); avoid interfaces, packages, and other features unless a Lite compile has confirmed they work. Generate loops need the `generate`/`endgenerate` keywords and a `genvar` declared before the loop; Lite rejects `for (genvar i = ...)` and loops without `generate`, although Questa accepts both.
- The required skills below were verified against Quartus Prime Pro on Agilex 5. Their methods apply here, but specific message and Design Assistant rule IDs may differ in Quartus Lite; check the Lite compile reports rather than assuming the Pro IDs.

## Required Skills

When working in this directory, read and follow these project skills:

- **Project Creation (`altera-git`):** `skills/QuartusIQ-skills/project-creation/altera-git/SKILL.md`
  - Follow its rules for `.gitignore`, deciding what Quartus/source files to track vs. ignore, and keeping the project reproducible from a clean clone.
- **Design Closure (`quartus-sdc`):** `skills/QuartusIQ-skills/design-closure/quartus-sdc/SKILL.md`
  - Follow its rules for writing `.sdc` timing constraints, registering them in the `.qsf`, and verifying in compile logs that constraints actually bind (zero unmatched/ignored constraints) before reporting timing/PPA results.
