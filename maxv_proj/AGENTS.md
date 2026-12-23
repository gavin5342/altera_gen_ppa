# AGENTS.md — `maxv_proj/`

## Overview

Quartus builds of the family-independent designs (`../<design>/`) for the **Altera MAX V** CPLD/FPGA family. Each `maxv_proj/<design>/` holds only `README.md` and `synth/`; RTL, testbenches and simulation stay in `../<design>/`. Do not copy or fork RTL into this directory; if MAX V needs different behaviour, parameterize the design.
Inherits all rules from the repository root `AGENTS.md`.

## Device & Pins

- Target device: **5M40ZM64C4N** (40 LEs), unless a build's `README.md` says otherwise.
- **Pin locations** are left unassigned so Quartus chooses them. Do not add `set_location_assignment` lines until the chosen pins are back-annotated. Do set `IO_STANDARD "3.3-V LVCMOS"` on every pin.
- Power Analyzer settings live in `synth/create_project.tcl`: typical device, Tj = 70 °C, and an input toggle rate stated in the build's `README.md`.

## Tools

- **Quartus:** Quartus Prime Lite Edition 25.1std.0 (Build 1129). MAX V is not supported by Quartus Prime Pro; do not use Pro-only files, flows, or settings. As a Lite project, only the `search*` tools of `quartus-mcp` may be used (see root `AGENTS.md`).
- Quartus Lite/Standard supports only a subset of SystemVerilog 2012. Keep synthesizable RTL to plain constructs (`logic`, `always_ff`, `always_comb`, `localparam`, `typedef enum`); avoid interfaces, packages, and other features unless a Lite compile has confirmed they work.
- The required skills below were verified against Quartus Prime Pro on Agilex 5. Their methods apply here, but specific message and Design Assistant rule IDs may differ in Quartus Lite; check the Lite compile reports rather than assuming the Pro IDs.

## Required Skills

When working in this directory, read and follow these project skills:

- **Project Creation (`altera-git`):** `skills/QuartusIQ-skills/project-creation/altera-git/SKILL.md`
  - Follow its rules for `.gitignore`, deciding what Quartus/source files to track vs. ignore, and keeping the project reproducible from a clean clone.
- **Design Closure (`quartus-sdc`):** `skills/QuartusIQ-skills/design-closure/quartus-sdc/SKILL.md`
  - Follow its rules for writing `.sdc` timing constraints, registering them in the `.qsf`, and verifying in compile logs that constraints actually bind (zero unmatched/ignored constraints) before reporting timing/PPA results.
