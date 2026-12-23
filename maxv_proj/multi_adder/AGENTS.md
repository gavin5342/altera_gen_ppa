# AGENTS.md — `maxv_proj/multi_adder`

## Project Overview

Parameterizable chain of registered adders targeting the **Altera MAX V** CPLD/FPGA family, used to measure power with every adder busy on every clock.
Inherits all language, coding, clock/reset, and Quartus synthesis rules from the repository root `AGENTS.md`.
See `README.md` for the functional specification.

## Design Priority

- The purpose is to measure power and Fmax for `NUM_ADDERS` × `WIDTH`-bit adds per clock. Keep exactly one `WIDTH`-bit adder per stage, every adder registered, and add no features or control logic beyond what `README.md` specifies.
- Do not let synthesis remove or merge adders: every adder must drive an output (`msb_o`).

## Deviations from Root Rules

- **No reset.** This design is datapath only and has no reset input.
- **Pin locations** are left unassigned so Quartus chooses them. Do not add `set_location_assignment` lines until the chosen pins are back-annotated. Do set `IO_STANDARD "3.3-V LVCMOS"` on every pin.

## Tools

- **Quartus:** Quartus Prime Lite Edition 25.1std.0 (Build 1129). MAX V is not supported by Quartus Prime Pro; do not use Pro-only files, flows, or settings. As a Lite project, only the `search*` tools of `quartus-mcp` may be used (see root `AGENTS.md`).
- **Simulator:** Questa Altera FPGA Edition-64 2025.2. Simulation scripts live in `sim/` and run with `sim/gen/` as the working directory. Testbenches may use non-synthesizable SystemVerilog 2012 that Questa supports.
- Quartus Lite/Standard supports only a subset of SystemVerilog 2012. Keep synthesizable RTL to plain constructs (`logic`, `always_ff`, `always_comb`, `localparam`, `typedef enum`); avoid interfaces, packages, and other features unless a Lite compile has confirmed they work.
- The required skills below were verified against Quartus Prime Pro on Agilex 5. Their methods apply here, but specific message and Design Assistant rule IDs may differ in Quartus Lite; check the Lite compile reports rather than assuming the Pro IDs.

## Required Skills

When working in this directory, read and follow these project skills:

- **Project Creation (`altera-git`):** `skills/QuartusIQ-skills/project-creation/altera-git/SKILL.md`
  - Follow its rules for `.gitignore`, deciding what Quartus/source files to track vs. ignore, and keeping the project reproducible from a clean clone.
- **Design Closure (`quartus-sdc`):** `skills/QuartusIQ-skills/design-closure/quartus-sdc/SKILL.md`
  - Follow its rules for writing `.sdc` timing constraints, registering them in the `.qsf`, and verifying in compile logs that constraints actually bind (zero unmatched/ignored constraints) before reporting timing/PPA results.
