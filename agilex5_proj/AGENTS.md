# AGENTS.md — `agilex5_proj/`

## Overview

Quartus builds of the family-independent designs (`../<design>/`) for the **Altera Agilex 5** (E-Series) FPGA family. Each build directory `agilex5_proj/<design>_<device>/` holds only `README.md` and `synth/build.tcl`; the build flow is shared in `../synth/`, and RTL, testbenches and simulation stay in `../<design>/`. Do not copy or fork RTL into this directory; if Agilex 5 needs different behaviour, parameterize the design.
Inherits all rules from the repository root `AGENTS.md`.

## Device & Pins

- The E-Series dies come in two device groups, and the results report them as two families, **Agilex 5E group B** and **Agilex 5E group A**. The group is the letter after the density in the part number (A5EC065**A**B23AE1V is group A, A5EA007**B**B15AE4S group B). Group B goes down to the 005 die and to speed grade 4 at best; group A has the larger dies only (013 to 065) and offers speed grades 1-3.
- Devices:
  - **A5EA007BB15AE4S**, group B (69,030 LEs, 23,400 ALMs, 179 M20K, 94 DSP blocks; B15A 351-pin VPBGA, 15 mm × 15 mm; speed grade 4, fixed voltage; specification code A: no HPS, transceivers or cryptographic services). Builds are suffixed `_a5ea007`. Its logic, M20K and DSP counts are the same as the Agilex 3 A3CY065.
  - **A5EC013BM16AE4S**, group B (138,060 LEs, 46,800 ALMs, 358 M20K, 188 DSP blocks; M16A 896-pin MBGA, 16 mm × 16 mm, the package of the Agilex 3 A3CW135; speed grade 4, fixed voltage; specification code C: transceivers and cryptographic services, no HPS). Builds are suffixed `_a5ec013`.
  - **A5EC065AB23AE1V**, group A (656,080 LEs, 222,400 ALMs, 1,611 M20K, 846 DSP blocks; B23A 839-pin VPBGA, 23 mm × 23 mm; speed grade 1, the fastest, SmartVID; specification code C). Builds are suffixed `_a5ec065`. The 065 die is the die of the Agilex 5 E-Series 065B Modular Development Kit (A5ED065BB32AE4S, group B).
- The originally requested A5EA013BM16AE4S and A5EA013AM16AE1S do not exist in Quartus Prime Pro 26.3: the A5EA013 die is offered only in the B23B package, and speed grade 1 only on the 043, 052 and 065 group A dies, all as SmartVID (`V`) parts. A5EC013BM16AE4S and A5EC065AB23AE1V were chosen instead.
- Each build sets its device and the design's parameters explicitly in `synth/build.tcl`, and its Quartus project is named after the build directory so reports from different builds never share a name.
- Size `multi_adder` builds to use 80-100% of the logic, fitted for speed as set out in the root `AGENTS.md`; the embedded RAM and DSP blocks are left unused. As on Agilex 3, the Fitter places two 8-bit adders per 10-ALM LAB, but Agilex 5 needs one or two LABs more for the same adder count, so builds use slightly fewer than two adders per LAB. Size `pulse_cnt` builds to the largest channel count that fits the pins and meets timing. Record the sizing in the build's `README.md`.
- **Pin locations** are left unassigned so Quartus chooses them. Do not add `set_location_assignment` lines until the chosen pins are back-annotated.
- **I/O standard: every pin is 1.8 V LVCMOS** (Quartus name `"1.8-V LVCMOS"`), as on Agilex 3. Single-ended 1.8 V is available only on HVIO pins (HSIO single-ended I/O is 1.0-1.2 V), so a build's single-ended pins must fit the package's HVIO count: 80 on the A5EA007 (B15A, banks 6A, 6B, 6E and 6F), 40 on the A5EC013 (M16A, banks 5A and 5B) and 120 on the A5EC065 (B23A, banks 5A, 5B and 6A-6D). `../synth/create_project.tcl` sets the standard from the family, on every pin as Agilex 3 needs, so builds do not set it.
- **LVDS clock:** the root `AGENTS.md` rule applies (Fmax step 4). Agilex 5 has the Agilex 3 I/O: LVDS is supported through the **1.3 V True Differential Signaling** standard on HSIO pins (`set_instance_assignment -name IO_STANDARD "1.3V TRUE DIFFERENTIAL SIGNALING" -to sys_clk`).
- Power Analyzer settings are shared in `../synth/create_project.tcl`: typical device, Tj = 70 °C. Power is vectorless only, at the input toggle rate set in `../synth/<design>_power.tcl`; do not use `--power-sim` (see root `AGENTS.md`). State that rate in the build's `README.md`. As on Agilex 3 (see `../agilex3_proj/AGENTS.md`), Quartus Prime Pro 26.3 has "Use vectorless estimation" Off for Agilex 5: input toggle rates do not propagate, and every internal node takes the default toggle rate (12.5%, or 50% for `multi_adder`, set for both families in `../synth/multi_adder_power.tcl`).
- **Fmax limits.** Speed grade 4 does not have the 414.94 MHz cap of the Agilex 3 -6 parts, but the minimum pulse width of the core registers still restricts Fmax, and the limit depends on the die and on the fit: 748.5-759.3 MHz on the A5EA007 and 619.58-629.72 MHz on the A5EC013 (`multi_adder` trial and build), 690.61-693.48 MHz on the speed-grade-1 A5EC065 (`pulse_cnt`). The FIR builds with DSP blocks and M20Ks are also restricted by a minimum period of the core (514.4 MHz on the A5EC013, 559.28 MHz on the A5EC065 in 800 MHz trials). These restrictions fail on thousands to hundreds of thousands of core endpoints, not on the `sys_clk` pin, so an LVDS clock does not lift them.
- **Practical Fmax.** Altera's published Nios V Fmax for Agilex 5 (358 / 339 / 239 MHz for /c, /m, /g) is from the A5EC065BB32AE4S, a group B speed-grade-4 device, so it applies directly to the group B row of `docs/data/families.csv`. There is no published figure for group A or speed grade 1; the group A row uses the same values as a lower bound.

## Tools

- **Quartus:** Quartus Prime Pro Edition 26.3.0 (Build 114), in `/opt/altera/qpro_26_3`. Agilex 5 is not supported by Quartus Prime Lite. Run `source setup_env_pro.sh` (not `setup_env.sh`) before `../synth/build.sh`.
- Compiles warn that Agilex 5 designs should use the Reset Release IP (Critical Warning 20759); the benchmark designs do not, which affects configuration on hardware but not PPA.
- Agilex 5 is a Hyperflex architecture: the Fitter's Hyper-Retimer moves registers into the routing. Read Fmax reports and Fitter messages as the `hyperflex-design` skill describes. Timing corners are named after the core voltage (e.g. `Slow fix4 0C Model` for a fixed-voltage speed-grade-4 part).
- Shared RTL must still compile with Quartus Prime Lite for the other families, so do not use SystemVerilog features that only Pro accepts.
- **`quartus-mcp`: every tool is allowed here**, with the same limits as in `../agilex3_proj/AGENTS.md`: `../synth/build.sh` stays the flow of record, MCP compiles are only for cross-checks and diagnosis on trial copies outside the repository, and never change a build's project in `synth/gen/` with the MCP project tools.

## Required Skills

When working in this directory, read and follow these project skills:

- **Project Creation (`altera-git`):** `skills/QuartusIQ-skills/project-creation/altera-git/SKILL.md`
- **Quartus MCP (`quartus-mcp`):** `skills/QuartusIQ-skills/tools_setup/quartus-mcp/SKILL.md`
- **Design Closure (`quartus-sdc`):** `skills/QuartusIQ-skills/design-closure/quartus-sdc/SKILL.md`
- **Hyperflex design (`hyperflex-design`):** `skills/QuartusIQ-skills/design-creation/hyperflex-design/SKILL.md`
