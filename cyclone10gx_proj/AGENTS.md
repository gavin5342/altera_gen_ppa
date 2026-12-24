# AGENTS.md — `cyclone10gx_proj/`

## Overview

Quartus builds of the family-independent designs (`../<design>/`) for the **Altera Cyclone 10 GX** FPGA family. Each build directory `cyclone10gx_proj/<design>_<device>/` holds only `README.md` and `synth/build.tcl`; the build flow is shared in `../synth/`, and RTL, testbenches and simulation stay in `../<design>/`. Do not copy or fork RTL into this directory; if Cyclone 10 GX needs different behaviour, parameterize the design.
Inherits all rules from the repository root `AGENTS.md`.

## Device & Pins

- Device: **10CX220YU484E6G** (220,000 LEs, 80,330 ALMs, 484-pin UBGA, 19 mm × 19 mm, 0.8 mm pitch; 188 GPIO, 70 LVDS pairs, at most 48 3 V I/O pins). Builds are suffixed `_10cx220`. The ordering code is 10CX220YU19E6G; Quartus names the same part 10CX220YU484E6G, which is what `build.tcl` must set. This is the only Cyclone 10 GX device built, so it is both the smallest and largest device in `docs/data/families.csv`.
- Each build sets its device and the design's parameters explicitly in `synth/build.tcl`, and its Quartus project is named after the build directory so reports from different builds never share a name.
- Size `multi_adder` builds to use 80-100% of the logic, fitted for speed as set out in the root `AGENTS.md` (`fit_clock_mhz` just below the Fmax of an over-constrained trial fit; fewer adders if utilization limits Fmax); the embedded RAM and DSP blocks are left unused. Size `pulse_cnt` builds to the largest channel count that fits the pins and meets timing. Record the sizing in the build's `README.md`.
- **Pin locations** are left unassigned so Quartus chooses them. Do not add `set_location_assignment` lines until the chosen pins are back-annotated.
- **I/O standard: every pin is 1.8 V** (Quartus name `"1.8 V"`), not the 3.3-V LVCMOS of the Lite families. 1.8 V is the standard I/O voltage of Cyclone 10 GX, and its LVDS I/O banks, which hold every user pin outside the single 3 V I/O bank (at most 48 pins), support up to 1.8 V. `../synth/create_project.tcl` sets it from the family (`STRATIX_DEVICE_IO_STANDARD "1.8 V"`), so builds do not set it. A trial compile on the 10CX220YU484E6G confirmed that every pin was placed as 1.8-V, in 1.8 V banks.
- **LVDS clock:** the root `AGENTS.md` rule applies (Fmax step 4). If the toggle rate of the 1.8 V `sys_clk` pin restricts Fmax, put `sys_clk` on an LVDS pair in the build's `build.tcl` (`set_instance_assignment -name IO_STANDARD LVDS -to sys_clk`), give the unrestricted Fmax as well, and check the bank VCCIO the Fitter chose. LVDS runs on the 1.8 V LVDS I/O banks, so it shares a bank VCCIO with the 1.8 V pins; a trial compile placed an LVDS `sys_clk` in bank 2A at 1.8 V VCCIO.
- Power Analyzer settings are shared in `../synth/create_project.tcl`: typical device, Tj = 70 °C. Power is vectorless by default (`../synth/<design>_power.tcl` sets a design's input toggle rate); `--power-sim` uses the gate-level power simulation instead. State in the build's `README.md` which the reported figures use.

## Tools

- **Quartus:** Quartus Prime Pro Edition 26.3.0 (Build 114), in `/opt/altera/qpro_26_3`. Cyclone 10 GX is not supported by Quartus Prime Lite. Run `source setup_env_pro.sh` (not `setup_env.sh`) before `../synth/build.sh`; it sets `QUARTUS_ROOTDIR` to the Pro install and keeps the same Questa and license settings.
- The shared flow in `../synth/` was written with Quartus Prime Lite. Under Pro, `build.sh --compile-only` has been confirmed to work: project creation, compile, and its constraint, unconstrained-path and slack checks. The power steps and the report parsing in `docs/scripts/collect_power.py` have not been run under Pro yet; fix any differences in the shared scripts, keyed on the family, rather than in this directory.
- `--power-sim`: the Pro install has `cyclone10gx_atoms.v` (and `mentor/cyclone10gx_atoms_ncrypt.v`) in `$QUARTUS_ROOTDIR/eda/sim_lib`, which matches the library names `create_project.tcl` derives from the family. Check whether `quartus_eda` writes SDF timing; if not, the simulation is zero-delay, as for MAX 10 and Cyclone V.
- Shared RTL must still compile with Quartus Prime Lite for the other families, so do not use SystemVerilog features that only Pro accepts.
- Builds run through `../synth/build.sh` like every other family, so use only the `search*` tools of `quartus-mcp` here (see root `AGENTS.md`).

## Required Skills

When working in this directory, read and follow these project skills:

- **Project Creation (`altera-git`):** `skills/QuartusIQ-skills/project-creation/altera-git/SKILL.md`
  - Follow its rules for `.gitignore`, deciding what Quartus/source files to track vs. ignore, and keeping the project reproducible from a clean clone.
- **Design Closure (`quartus-sdc`):** `skills/QuartusIQ-skills/design-closure/quartus-sdc/SKILL.md`
  - Follow its rules for writing `.sdc` timing constraints, registering them in the `.qsf`, and verifying in compile logs that constraints actually bind (zero unmatched/ignored constraints) before reporting timing/PPA results.
