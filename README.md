# altera_gen_ppa
Review PPA across Altera FGPA families.

The reason for this project is to support a submission for FPGA Conference:
## The need for speed: Why energy-efficient systems use fast clocks

### Abstract:
FPGAs are increasingly used in SWaP-C (size, weight, power and cost) constrained systems in applications such as robotics; autonomous vehicles; aerospace & defence.

As the FPGAs that vendors class as low power and/or low cost become more capable, it is essential that designers use fast operating frequencies for data processing to limit the use of resources.  By reducing the number of resources (e.g. DSP blocks, RAM, LUTs) through time sharing and narrow data-paths, a smaller device becomes feasible, enabling a smaller package, lower power (including lower static power) and lower cost.

Companies that do not make use of the higher performance available in the latest families are leaving cost and energy savings on the table.

## Structure
A series of representative projects demonstrate realistic PPA per family.  Each project is synthesised with Quartus, and the reports are parsed by Python scripts that generate tables and [matplotlib](https://matplotlib.org/) plots.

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
maxv_proj/multi_adder/synth/build.sh           # compile, timing and power for each power_project in the CSV
.venv/bin/python docs/scripts/collect_power.py # copy total and static power from the power reports into the CSV
.venv/bin/python docs/scripts/gen_results.py   # regenerate the table in results.md and the SVG plots
```

Commit the updated CSV, SVGs and `results.md` together.
