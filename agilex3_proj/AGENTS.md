# AGENTS.md — `agilex3_proj/`

## Overview

Quartus builds of the family-independent designs (`../<design>/`) for the **Altera Agilex 3** (C-Series) FPGA family. Each build directory `agilex3_proj/<design>_<device>/` holds only `README.md` and `synth/build.tcl`; the build flow is shared in `../synth/`, and RTL, testbenches and simulation stay in `../<design>/`. Do not copy or fork RTL into this directory; if Agilex 3 needs different behaviour, parameterize the design.
Inherits all rules from the repository root `AGENTS.md`.

## Device & Pins

- Devices:
  - **A3CY065BM12AE6S** (65,490 LEs, 22,200 ALMs, M12A 529-pin MBGA, 12 mm × 12 mm, 0.5 mm pitch; 160 HVIO, 96 HSIO, no HPS or transceivers). Builds are suffixed `_a3cy065`.
  - **A3CW135BM16AE6S** (135,110 LEs, 45,800 ALMs, M16A 896-pin MBGA, 16 mm × 16 mm, 0.5 mm pitch; 40 HVIO, 192 HSIO, 48 HPS I/O, 4 transceivers, Arm Cortex-A55 HPS). Builds are suffixed `_a3cw135`. It is the device on the Agilex 3 C-Series Development Kit.
- The requested smallest device, A3CW065BM12AE6S, does not exist. The A3C065 die is offered only with specification codes Y and Z, and the M12A package supports neither the HPS nor transceivers (Agilex 3 C-Series Product Table; Device Migration Guidelines). A3CY065BM12AE6S is the same die, package and speed grade, without the HPS. In the specification code, W has the HPS and Y has none; both have EMIF, MIPI, PUF and SPDM attestation.
- The HPS of the A3CW135 is left unused, but it is present in its power model. When comparing the two devices, remember that the larger one is a W (SoC) part and the smaller a Y (FPGA-only) part; A3CY135BM16AE6S is the FPGA-only equivalent if a like-for-like comparison is needed.
- Each build sets its device and the design's parameters explicitly in `synth/build.tcl`, and its Quartus project is named after the build directory so reports from different builds never share a name.
- Size `multi_adder` builds to use 80-100% of the logic, fitted for speed as set out in the root `AGENTS.md` (`fit_clock_mhz` just below the Fmax of an over-constrained trial fit; fewer adders if utilization limits Fmax); the embedded RAM and DSP blocks are left unused. Size `pulse_cnt` builds to the largest channel count that fits the pins and meets timing. Record the sizing in the build's `README.md`.
- **Pin locations** are left unassigned so Quartus chooses them. Do not add `set_location_assignment` lines until the chosen pins are back-annotated.
- **I/O standard: every pin is 1.8 V LVCMOS** (Quartus name `"1.8-V LVCMOS"`; `"1.8-V"` is a different standard, used for HPS pins), not the 3.3-V LVCMOS of the Lite families. Single-ended 1.8 V is available only on HVIO pins (HVIO supports 1.8, 2.5 and 3.3 V LVCMOS; HSIO single-ended I/O is 1.0-1.2 V), so a build's single-ended pins must fit the HVIO count: 160 on the A3CY065 (M12A), only 40 on the A3CW135 (M16A). Size designs with many pins accordingly and record it in the build's `README.md`. `../synth/create_project.tcl` sets the standard from the family, so builds do not set it. On Agilex 3 the device-wide `STRATIX_DEVICE_IO_STANDARD` alone is not enough: the Fitter reports it but then cannot place any pin (error 179009, with either 1.8-V or 3.3-V LVCMOS). `create_project.tcl` therefore also assigns `IO_STANDARD "1.8-V LVCMOS"` to every pin (`-to *`). A trial compile on the A3CY065BM12AE6S confirmed that every pin was placed as 1.8-V LVCMOS in the HVIO banks (6A-6H) at 1.8 V VCCIO.
- **LVDS clock:** the root `AGENTS.md` rule applies (Fmax step 4). If the toggle rate of the 1.8 V `sys_clk` pin restricts Fmax, put `sys_clk` on a differential pair in the build's `build.tcl`, give the unrestricted Fmax as well, and check the bank VCCIO the Fitter chose. Agilex 3 has no I/O standard called LVDS: LVDS is supported through the **1.3 V True Differential Signaling** standard (LVDS compatible, up to 1.25 Gbps) on HSIO pins, with a 1.3 V HSIO VCCIO. Set it with `set_instance_assignment -name IO_STANDARD "1.3V TRUE DIFFERENTIAL SIGNALING" -to sys_clk`; this named-pin assignment overrides the 1.8-V LVCMOS wildcard from `create_project.tcl`. A trial compile placed `sys_clk` as 1.3-V True Differential Signaling in HSIO bank 3A_T at 1.3 V VCCIO, while the other pins stayed on 1.8 V HVIO, so the clock never shares a bank with them.
- Power Analyzer settings are shared in `../synth/create_project.tcl`: typical device, Tj = 70 °C. Power is vectorless by default (`../synth/<design>_power.tcl` sets a design's input toggle rate); `--power-sim` uses the gate-level power simulation instead. State in the build's `README.md` which the reported figures use.

## Tools

- **Quartus:** Quartus Prime Pro Edition 26.3.0 (Build 114), in `/opt/altera/qpro_26_3`. Agilex 3 is not supported by Quartus Prime Lite. Run `source setup_env_pro.sh` (not `setup_env.sh`) before `../synth/build.sh`; it sets `QUARTUS_ROOTDIR` to the Pro install and keeps the same Questa and license settings.
- The shared flow in `../synth/` was written with Quartus Prime Lite. Under Pro, `build.sh --compile-only` has been confirmed to work: project creation, compile, and its constraint, unconstrained-path and slack checks. The power steps and the report parsing in `docs/scripts/collect_power.py` have not been run under Pro yet; fix any differences in the shared scripts, keyed on the family, rather than in this directory. Compiles warn that Agilex 3 designs should use the Reset Release IP (Critical Warning 20759); the benchmark designs do not, which affects configuration on hardware but not PPA.
- `--power-sim`: Agilex 3 simulation atoms are the shared `tennm_atoms.sv` (and `mentor/tennm_atoms_ncrypt.sv`) in `$QUARTUS_ROOTDIR/eda/sim_lib`, not a library named after the family, so `create_project.tcl` needs an Agilex 3 entry (like its MAX 10 exception) before gate-level power simulation can run.
- Agilex 3 is a Hyperflex architecture: the Fitter's Hyper-Retimer moves registers into the routing. Fmax reports and Fitter messages differ from the Lite families; read them as the `hyperflex-design` skill describes.
- Shared RTL must still compile with Quartus Prime Lite for the other families, so do not use SystemVerilog features that only Pro accepts.
- Builds run through `../synth/build.sh` like every other family, so use only the `search*` tools of `quartus-mcp` here (see root `AGENTS.md`).

## Required Skills

When working in this directory, read and follow these project skills:

- **Project Creation (`altera-git`):** `skills/QuartusIQ-skills/project-creation/altera-git/SKILL.md`
  - Follow its rules for `.gitignore`, deciding what Quartus/source files to track vs. ignore, and keeping the project reproducible from a clean clone.
- **Design Closure (`quartus-sdc`):** `skills/QuartusIQ-skills/design-closure/quartus-sdc/SKILL.md`
  - Follow its rules for writing `.sdc` timing constraints, registering them in the `.qsf`, and verifying in compile logs that constraints actually bind (zero unmatched/ignored constraints) before reporting timing/PPA results.
- **Hyperflex design (`hyperflex-design`):** `skills/QuartusIQ-skills/design-creation/hyperflex-design/SKILL.md`
  - Follow its rules for writing RTL the Hyper-Retimer can retime and for measuring Fmax changes honestly.
