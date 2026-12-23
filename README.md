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
| `docs/scripts/` | Python/matplotlib scripts that generate the plots and tables |

Plots are generated, never hand-edited: re-run the scripts after re-synthesising a project and commit the updated SVGs and `results.md` together.
