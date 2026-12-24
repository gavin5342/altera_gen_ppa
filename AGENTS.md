# AGENTS.md

## Project Overview

This repository (`altera_gen_ppa`) evaluates Power, Performance, and Area (PPA) across Altera FPGA families. All hardware design code in this project is written in Verilog / SystemVerilog.

## Scope & Subfolder Projects

- This `AGENTS.md` at the repository root applies to **all subfolders** under `altera_gen_ppa/` (e.g. individual projects in `project_a/`, `project_b/`, ...), provided this root folder is opened as the workspace.
- A subfolder may contain its own `AGENTS.md` with project-specific rules. Nested files are combined with this parent file, with the more specific (closer) instructions taking precedence — subfolder files only need to state deviations from the rules here.
- Projects located **outside** this repository do not inherit this file automatically; copy or symlink it into those repos, or open the common parent folder as the workspace.

## Language & Standard

- **Language:** SystemVerilog 2012 (IEEE 1800-2012).
- Use `.sv` for SystemVerilog source files.
- Do not use features introduced after IEEE 1800-2012.
- Prefer standard SystemVerilog 2012 constructs (`logic`, `always_ff`, `always_comb`, `localparam`, `enum`, `typedef`, `struct packed`, etc.) over legacy Verilog-2001 equivalents (`reg`, `always @(*)`, etc.).

## FPGA project structure
Designs are family-independent and live at the repository root. Each FPGA family has a `<family>_proj/` directory holding only the Quartus builds of those designs for that family.

```
<design>/                 # e.g. pulse_cnt/, multi_adder/
| - AGENTS.md             # design-specific rules
| - README.md             # functional specification, ports, simulation, list of builds
| - src/                  # SystemVerilog synthesizable source files
| - tb/                   # SystemVerilog testbench files
| - sim/                  # simulation scripts for Questa
| - | - gen/              # simulation output - compiled libraries, logs. pwd of Questa should be here for sim
synth/                    # Quartus flow shared by every build (see below)
| - build.sh              # synth/build.sh <family>_proj/<design>_<device>: compile, checks, power
| - create_project.tcl    # project settings shared by all builds, incl. Power Analyzer conditions
| - sta_report.tcl        # clock and slack summary
| - static_vs_tj.sh       # static power at Tj 30-85 C, typical and maximum model, on an existing compile
| - <design>.sdc          # timing constraints of one design, shared by all its builds
<family>_proj/            # e.g. maxv_proj/
| - AGENTS.md             # family/device and Quartus edition rules
| - <design>_<device>/    # e.g. pulse_cnt_5m40/; Quartus project name = directory name
| - | - README.md         # device, build, power settings, pins
| - | - synth/
| - | - | - build.tcl     # this build only: device, design parameters, fit clock, pin locations
| - | - | - gen/          # output directory for reports, db and programming files
```

- **Agilex 5 E-Series is two families in the results.** Group B and group A (the letter after the density in the part number: A5EC013**B**M16AE4S is group B, A5EC065**A**B23AE1V group A) differ in dies, speed grades and core voltage, so every table, plot and CSV (`docs/data/families.csv`, `docs/data/static_vs_tj.csv`) reports them as separate families named `Agilex 5E group B` and `Agilex 5E group A`, each with its own smallest and largest device, colour and row. Never merge or average them into one "Agilex 5" entry. Both are built in the one `agilex5_proj/` directory; Quartus itself names both family `Agilex 5`, so family-dependent flow settings in `synth/` match on `Agilex 5` and cover both.
- Never copy RTL into a `<family>_proj/` directory. Differences between families are handled with parameters, set per build.
- When adding a family build for a design, add it to the design's `README.md` Builds table.
- Keep the minimum in a build directory: only what differs between builds goes in its `synth/build.tcl`. Anything two builds would share (project and tool settings, Power Analyzer settings, timing constraints, build steps and checks) goes in the top-level `synth/`. Family-specific needs are derived from the device where possible (e.g. family from the part number) rather than copied into each build.
- **Power is vectorless only.** Do not run `synth/build.sh --power-sim` and do not write power testbenches. On the eight `multi_adder` builds, vectorless estimation at the right input toggle rate came within 4% of the post-fit gate-level simulation, at 50 MHz and at Fmax (`docs/data/power_method.csv`), so the simulation is not worth its run time. The input toggle rate is what matters: the Quartus default of 12.5% underestimated the random-data `multi_adder` by up to 2.6×. Every design that reports power sets the activity its inputs see in operation in `synth/<design>_power.tcl` (`POWER_DEFAULT_INPUT_IO_TOGGLE_RATE`, or `POWER_TOGGLE_RATE_PERCENTAGE` per pin, since the Power Analyzer ignores wildcard targets), and the build's `README.md` states that rate. `--power-sim` and the existing `<design>/tb/<design>_power_tb.sv` files are kept only to reproduce that comparison. `synth/build.sh --power-only` reruns just the power step on an existing compile.
- **Fmax is measured from a fit made for speed, never from a 50 MHz fit.** The Fitter stops optimizing once the constraint is met, so a 50 MHz fit reports whatever Fmax it happened to leave (the 5CEFA9 `multi_adder` reported 79.5 MHz at 50 MHz and 262.9 MHz when pushed). For any build whose Fmax is reported:
  1. Run a trial compile (`synth/build.sh --compile-only` on a copy of the build) with `fit_clock_mhz` well above the expected Fmax, and read the Fmax it reaches.
  2. Set the build's `fit_clock_mhz` a few percent below that, so the real build meets timing with no negative slack, and record the trial in `build.tcl` and the build's `README.md`. The `pulse_cnt` `build.tcl` also sets `practical_fmax_mhz`; `synth/build.sh` estimates power of the other designs at the practical Fmax, the lower of that clock and the family's fastest Nios V core in `docs/data/families.csv` (`docs/scripts/practical_fmax.py`), or at their own Fmax if it is lower (`<build>.practical.pow.*`) and `docs/scripts/collect_power.py` reads it from there.
  3. If utilization limits Fmax (a fuller device reaches a clearly lower Fmax than a less full one of the same family and speed grade), reduce it through the design parameters (e.g. `NUM_ADDERS`) rather than reporting the low Fmax, and record the trial fits.
  4. Report the Timing Analyzer's restricted Fmax at the slowest corner. When it is capped by a device limit, say so and give the unrestricted Fmax as well. If the cap is the toggle rate of the clock pin's I/O standard (e.g. 250 MHz for 3.3-V LVCMOS, or whatever the Timing Analyzer reports for the 1.8 V pins of Cyclone 10 GX and Agilex 3) and the family has LVDS inputs, set `sys_clk` to LVDS in the build's `build.tcl` (`set_instance_assignment -name IO_STANDARD LVDS -to sys_clk`; Agilex 3 uses its LVDS-compatible 1.3 V True Differential Signaling standard instead, see `agilex3_proj/AGENTS.md`) and check the bank VCCIO the Fitter chose in the fit report's I/O Bank Usage table.
  Designs run at an operating clock rather than at their Fmax (e.g. `pulse_cnt`) set `fit_clock_mhz` to 0.8 × the practical Fmax, the restricted Fmax of the trial in step 1 (with the LVDS clock of step 4 where it fits), and record the trial in `build.tcl` and the build's `README.md`. The `pulse_cnt` `build.tcl` also sets `practical_fmax_mhz`; `synth/build.sh` estimates power of the other designs at the practical Fmax, the lower of that clock and the family's fastest Nios V core in `docs/data/families.csv` (`docs/scripts/practical_fmax.py`), or at their own Fmax if it is lower (`<build>.practical.pow.*`) and `docs/scripts/collect_power.py` reads it from there.


## Coding Rules

### 1. Always Set `` `default_nettype none ``
- Every Verilog/SystemVerilog source file **must** begin with:
  ```systemverilog
  `default_nettype none
  ```
  to catch undeclared signals and typos at compile time.
- Restore `` `default_nettype wire `` at the end of each file so the directive does not leak into vendor/Altera IP or external files compiled later in the same compilation unit:
  ```systemverilog
  `default_nettype wire
  ```

### 2. Explicit Port Direction and Type in Port Lists
- Use ANSI-style module headers and **explicitly declare both the direction and data type for every port** in the port list.
- Never rely on implicit types or inherited direction/type from a preceding port.
- Declare inputs as `input wire logic`. With `` `default_nettype none `` an `input logic` port has no net type, and Questa rejects it (`vlog-2892`). Outputs driven by `always_ff`/`always_comb` or a single `assign` use `output logic`. Quartus Lite 25.1std accepts both forms.

```systemverilog
module example_block #(
    parameter int WIDTH = 8
) (
    input  wire logic             sys_clk,
    input  wire logic             sys_rst,
    input  wire logic [WIDTH-1:0] data_i,
    input  wire logic             valid_i,
    output logic      [WIDTH-1:0] data_o,
    output logic                  valid_o
);
```

### 3. Clocks and Resets
- **Clock naming:** Always suffix clock signals with `_clk` (e.g., `sys_clk`, `core_clk`).
- **Reset polarity & naming:** Prefer **active-high** resets, suffixed with `_rst` (e.g., `sys_rst`, `core_rst`).
- **Reset synchronization:** Assume asynchronous resets are synchronized in a top-level module (do not add redundant reset synchronizers inside lower-level blocks unless explicitly required).
- **Minimal reset usage:** Only use asynchronous resets for FSMs and other control/stateful logic that **must** start in a known state. Avoid resetting datapath registers unnecessarily to improve PPA (routing, area, and timing) on Altera FPGAs.

## Synthesis & Tool Compatibility

- All **synthesizable RTL** must compile cleanly with **Altera Quartus** (Quartus Prime).
- Stay within the Quartus-supported synthesizable subset of SystemVerilog 2012:
  - Avoid non-synthesizable constructs (e.g. `#` delays, `initial` blocks for reset logic unless explicitly targeting FPGA power-up initialization, dynamic arrays, classes, `fork`/`join`) in synthesizable modules.
  - Keep simulation-only code and testbenches strictly separated from synthesizable RTL.
  - Use explicit bit widths on literals and expressions to avoid Quartus width-mismatch warnings.
- **Quartus editions.** No single edition supports every family, so the family decides the edition. Set the environment before running `synth/build.sh`:

  | Families | Quartus | Environment |
  | --- | --- | --- |
  | MAX V, Cyclone IV E, Cyclone V, MAX 10 (`maxv_proj/`, `cyclone4e_proj/`, `cyclone5_proj/`, `max10_proj/`) | Quartus Prime Lite 25.1std | `source setup_env.sh` |
  | Cyclone 10 GX, Agilex 3, Agilex 5 (`cyclone10gx_proj/`, `agilex3_proj/`, `agilex5_proj/`) | Quartus Prime Pro 26.3 | `source setup_env_pro.sh` |

  Both environment scripts are machine-specific and ignored by git; they differ only in `QUARTUS_ROOTDIR`, and share the Questa and license settings. Shared RTL must compile in both editions, so keep to the Lite subset of SystemVerilog described in the family `AGENTS.md` files.
- **Pin I/O standard.** The Lite families use 3.3-V LVCMOS pins. Cyclone 10 GX and Agilex 3 use 1.8 V pins; see their `AGENTS.md` for the Quartus standard names and the LVDS clock option.

## Quartus MCP (`quartus-mcp`)

- At the repository top level, and in every subproject built with **Quartus Prime Lite**, use **only the `search*` tools** of the `quartus-mcp` server (`search_altera_docs`, `search_quartus_msgs`, `search_ip_knowledge_graph`, `search_community_docs`, `search_reference_designs`).
- Do not call any other `quartus-mcp` tool there (project, compile, report, `ip_*`, `vds_*`, `validate_installation`, etc.). They drive Quartus Prime Pro and do not apply to Lite projects. Run Lite builds with the project's own `synth/` scripts instead.
- A subproject built with Quartus Prime Pro may allow further `quartus-mcp` tools by stating so in its own `AGENTS.md`. `cyclone10gx_proj/`, `agilex3_proj/` and `agilex5_proj/` allow all of them; see their `AGENTS.md` for the limits.

## Results, Plots & Documentation

- Results are published as Markdown in `docs/results.md`, rendered by GitHub. Do not add a GitHub Pages site unless explicitly requested.
- All plots are generated with **Python / matplotlib** by scripts in `docs/scripts/`, and written to `docs/img/`. Never hand-edit generated plots or tables; regenerate them.
- Use the non-interactive backend (`matplotlib.use("Agg")`) so scripts run headless.
- **Always save every plot as two SVGs, a light and a dark variant**, named `<name>_light.svg` and `<name>_dark.svg`:
  - Light: `plt.style.use("default")`, white background (`facecolor="white"`).
  - Dark: `plt.style.use("dark_background")`, with a background matching GitHub dark mode (`facecolor="#0d1117"`).
  - Never save with a transparent background; it makes one of the two themes unreadable.
- Make SVG output reproducible so unchanged data gives an unchanged file: set `svg.hashsalt` to `"altera_gen_ppa"` and pass `metadata={"Date": None}` to `savefig`. Set the salt *inside* the style context (`with plt.style.context(style), plt.rc_context({"svg.hashsalt": "altera_gen_ppa"}):`) because `plt.style.use("default")` resets it.
- Embed plots in Markdown with a `<picture>` element so GitHub shows the variant matching the reader's theme:
  ```html
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="img/fmax_by_family_dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="img/fmax_by_family_light.svg">
    <img alt="Fmax by family" src="img/fmax_by_family_light.svg">
  </picture>
  ```
  Paths are relative to the Markdown file. Always include the `<img>` fallback (light variant) with meaningful `alt` text.
