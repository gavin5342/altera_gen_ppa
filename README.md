# altera_gen_ppa
Review PPA across Altera FGPA families.

The reason for this project is to support a submission for FPGA Conference:
## The need for speed: Why energy-efficient systems use fast clocks

### Abstract:
FPGAs are increasingly used in SWaP-C (size, weight, power and cost) constrained systems in applications such as robotics; autonomous vehicles; aerospace & defence.

As the FPGAs that vendors class as low power and/or low cost become more capable, it is essential that designers use fast operating frequencies for data processing to limit the use of resources.  By reducing the number of resources (e.g. DSP blocks, RAM, LUTs) through time sharing and narrow data-paths, a smaller device becomes feasible, enabling a smaller package, lower power (including lower static power) and lower cost.

Companies that do not make use of the higher performance available in the latest families are leaving cost and energy savings on the table.

## Structure
A few representative designs, each with its own testbench, are built for several families to demonstrate realistic PPA per family.  Each build is synthesised with Quartus, and the reports are parsed by Python scripts that generate tables and [matplotlib](https://matplotlib.org/) plots.

| Path | Contents |
|---|---|
| [`pulse_cnt/`](pulse_cnt/) | Design: pulse width counter read over SPI (RTL, testbench, simulation) |
| [`multi_adder/`](multi_adder/) | Design: chain of registered adders for the energy-per-add benchmark (RTL, testbench, simulation) |
| [`maxv_proj/`](maxv_proj/) | MAX V builds of the designs for the 5M40 and 5M2210 (`<design>_5m40/`, `<design>_5m2210/`): Quartus Prime Lite scripts only |
| [`docs/`](docs/) | Results page, data, plots and the scripts that generate them |

Designs are family-independent: RTL and testbenches live once at the top level, and each `<family>_proj/<design>_<device>/synth/` builds that RTL for one device, setting the design's parameters as needed.

## Tool setup
Before running the scripts, set these environment variables for your machine:

| Variable | Used by | Example |
| --- | --- | --- |
| `QUARTUS_ROOTDIR` | `<family>_proj/<design>_<device>/synth/build.sh` | `/opt/altera/qlite_25_1/quartus` |
| `QUESTA_ROOTDIR` | `<design>/sim/run.sh` | `/opt/altera/qpro/questa_fe` |
| `SALT_LICENSE_SERVER` | `<design>/sim/run.sh` (Questa license) | `1717@licserver` |

Questa 2025.2 reads its license from `SALT_LICENSE_SERVER`; setting only `LM_LICENSE_FILE` is not enough. Quartus Prime Lite needs no license.

The scripts run the tools from `$QUARTUS_ROOTDIR/bin` and `$QUESTA_ROOTDIR/bin` rather than whatever is first on `PATH`, and stop with an error if a variable is missing. A convenient way to set them is a `setup_env.sh` at the repository root that exports them, run with `source setup_env.sh`. That file is machine-specific and ignored by git.

## Results
See **[docs/results.md](docs/results.md)**.

The results page is plain Markdown rendered by GitHub, no GitHub Pages site is required.  Layout of `docs/`:

| Path | Contents |
|---|---|
| `docs/results.md` | Results page: tables and embedded plots |
| `docs/img/` | Generated plots, as SVG in light and dark variants |
| `docs/data/families.csv` | Per-family data: datasheet values entered by hand, total and static power copied from Quartus reports |
| `docs/scripts/` | Python/matplotlib scripts that generate the plots and tables |

Plots and tables are generated, never hand-edited. To refresh them after changing a design:

```bash
source setup_env.sh
python3 -m venv .venv && .venv/bin/pip install -r docs/scripts/requirements.txt   # first time only
maxv_proj/multi_adder_5m40/synth/build.sh      # compile, timing and power for each power_project_* build in the CSV
maxv_proj/multi_adder_5m2210/synth/build.sh
.venv/bin/python docs/scripts/collect_power.py # copy total and static power from the power reports into the CSV
.venv/bin/python docs/scripts/gen_results.py   # regenerate the table in results.md and the SVG plots
```

Commit the updated CSV, SVGs and `results.md` together.
