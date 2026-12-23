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
<family>_proj/            # e.g. maxv_proj/
| - AGENTS.md             # family/device and Quartus edition rules
| - <design>_<device>/    # e.g. pulse_cnt_5m40/; Quartus project name = directory name
| - | - README.md         # device, build, power settings, pins
| - | - synth/            # Quartus scripts; create_project.tcl references ../../../../<design>/src/ and sets parameters
| - | - | - gen/          # output directory for reports, db and programming files
```

- Never copy RTL into a `<family>_proj/` directory. Differences between families are handled with parameters, set per build.
- When adding a family build for a design, add it to the design's `README.md` Builds table.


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

## Quartus MCP (`quartus-mcp`)

- At the repository top level, and in every subproject built with **Quartus Prime Lite**, use **only the `search*` tools** of the `quartus-mcp` server (`search_altera_docs`, `search_quartus_msgs`, `search_ip_knowledge_graph`, `search_community_docs`, `search_reference_designs`).
- Do not call any other `quartus-mcp` tool there (project, compile, report, `ip_*`, `vds_*`, `validate_installation`, etc.). They drive Quartus Prime Pro and do not apply to Lite projects. Run Lite builds with the project's own `synth/` scripts instead.
- A subproject built with Quartus Prime Pro may allow further `quartus-mcp` tools by stating so in its own `AGENTS.md`.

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
