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
| [`fir/`](fir/) | Design: cascade of multichannel FIR filters that fills the DSP blocks, block RAM and logic, for the FIR operations-per-second and energy-per-operation benchmark (RTL, testbench, simulation) |
| [`synth/`](synth/) | Quartus build flow shared by every build: project settings, Power Analyzer settings, per-design timing constraints and power settings, optional gate-level power simulation |
| [`maxv_proj/`](maxv_proj/) | MAX V builds of the designs for the 5M40 and 5M2210 (`<design>_5m40/`, `<design>_5m2210/`): device and parameters only |
| [`cyclone4e_proj/`](cyclone4e_proj/) | Cyclone IV E builds for the EP4CE10 and EP4CE115 (`<design>_ep4ce10/`, `<design>_ep4ce115/`) |
| [`cyclone5_proj/`](cyclone5_proj/) | Cyclone V builds for the 5CEFA4 and 5CEFA9 (`<design>_5cefa4/`, `<design>_5cefa9/`) |
| [`max10_proj/`](max10_proj/) | MAX 10 builds for the 10M02 and 10M50 (`<design>_10m02/`, `<design>_10m50/`) |
| [`cyclone10gx_proj/`](cyclone10gx_proj/) | Cyclone 10 GX builds for the 10CX220 (`<design>_10cx220/`); Quartus Prime Pro |
| [`agilex3_proj/`](agilex3_proj/) | Agilex 3 builds for the A3CY065 and A3CW135 (`<design>_a3cy065/`, `<design>_a3cw135/`); Quartus Prime Pro |
| [`agilex5_proj/`](agilex5_proj/) | Agilex 5 E-Series builds for the A5EA007 and A5EC013 (group B) and A5EC065 (group A) (`<design>_a5ea007/`, `<design>_a5ec013/`, `<design>_a5ec065/`); Quartus Prime Pro |
| [`docs/`](docs/) | Results page, data, plots and the scripts that generate them |

Designs are family-independent: RTL and testbenches live once at the top level, and each `<family>_proj/<design>_<device>/synth/build.tcl` sets only the device and design parameters for one build.  Everything shared between builds is in [`synth/`](synth/); build with `synth/build.sh <family>_proj/<design>_<device>`.

## Tool setup
Before running the scripts, set these environment variables for your machine:

| Variable | Used by | Example |
| --- | --- | --- |
| `QUARTUS_ROOTDIR` | `synth/build.sh` | `/opt/altera/qlite_25_1/quartus` |
| `QUESTA_ROOTDIR` | `<design>/sim/run.sh`, and `synth/build.sh --power-sim` | `/opt/altera/qpro/questa_fe` |
| `SALT_LICENSE_SERVER` | as `QUESTA_ROOTDIR` (Questa license) | `1717@licserver` |

Questa 2025.2 reads its license from `SALT_LICENSE_SERVER`; setting only `LM_LICENSE_FILE` is not enough. Quartus Prime Lite needs no license.

The scripts run the tools from `$QUARTUS_ROOTDIR/bin` and `$QUESTA_ROOTDIR/bin` rather than whatever is first on `PATH`, and stop with an error if a variable is missing. A convenient way to set them is a `setup_env.sh` at the repository root that exports them, run with `source setup_env.sh`. That file is machine-specific and ignored by git.

Two Quartus editions are used, because no single edition supports every family:

| Families | Quartus | Environment |
| --- | --- | --- |
| MAX V, Cyclone IV E, Cyclone V, MAX 10 | Quartus Prime Lite 25.1std | `source setup_env.sh` |
| Cyclone 10 GX, Agilex 3, Agilex 5 | Quartus Prime Pro 26.3 | `source setup_env_pro.sh` |

`setup_env_pro.sh` is the same as `setup_env.sh` except that `QUARTUS_ROOTDIR` points at the Pro install (e.g. `/opt/altera/qpro_26_3/quartus`); it keeps the same Questa and license settings, and is also ignored by git. Source the one that matches the build's family before running `synth/build.sh`.

## Results
See **[docs/results.md](docs/results.md)**.  _Make sure to change static share from practical to abs max_

Power is estimated vectorless (a 50% toggle rate on the data inputs of `multi_adder` and `fir`, matching random data; see `synth/<design>_power.tcl`), not from post-fit gate-level simulation. A comparison on every `multi_adder` build at the same clocks found vectorless within 5% of simulation (3.6% at worst; see [Power estimation method](docs/results.md#power-estimation-method)), and it needs no simulator and runs in minutes rather than hours. `synth/build.sh --power-sim` still runs the simulation when a design needs it.

The results page is plain Markdown rendered by GitHub, no GitHub Pages site is required.  Layout of `docs/`:

| Path | Contents |
|---|---|
| `docs/results.md` | Results page: tables and embedded plots |
| `docs/img/` | Generated plots, as SVG in light and dark variants |
| `docs/data/families.csv` | Per-family data: datasheet values entered by hand; power, adder Fmax and FIR Fmax, power and operations per clock copied from Quartus reports and build settings |
| `docs/data/power_method.csv` | One-off comparison of simulated and vectorless `multi_adder` power, from the Quartus reports of each build |
| `docs/scripts/` | Python/matplotlib scripts that generate the plots and tables |

Plots and tables are generated, never hand-edited. To refresh them after changing a design:

```bash
source setup_env.sh
python3 -m venv .venv && .venv/bin/pip install -r docs/scripts/requirements.txt   # first time only
# compile, timing and vectorless power for each power_project_* and fir_project_* build in the CSV; the largest devices take up to
# 40 minutes each. Add --power-sim for power from gate-level simulation (hours on the largest devices), or
# --power-only to rerun just the power step on an existing compile.
for b in maxv_proj/multi_adder_5m40 maxv_proj/multi_adder_5m2210 \
         cyclone4e_proj/multi_adder_ep4ce10 cyclone4e_proj/multi_adder_ep4ce115 \
         cyclone5_proj/multi_adder_5cefa4 cyclone5_proj/multi_adder_5cefa9 \
         max10_proj/multi_adder_10m02 max10_proj/multi_adder_10m50 \
         cyclone4e_proj/fir_ep4ce10 cyclone4e_proj/fir_ep4ce115 \
         cyclone5_proj/fir_5cefa4 cyclone5_proj/fir_5cefa9 \
         max10_proj/fir_10m02 max10_proj/fir_10m50; do
    synth/build.sh $b || break
done
# Cyclone 10 GX and Agilex 3 builds need Quartus Prime Pro: build them the same way in a shell where
# setup_env_pro.sh was sourced instead of setup_env.sh.
.venv/bin/python docs/scripts/collect_power.py # copy practical Fmax, power (50 MHz, 100 MHz, practical Fmax and Fmax), adder and FIR Fmax from the reports into the CSV
.venv/bin/python docs/scripts/gen_results.py   # regenerate the table in results.md and the SVG plots
```

Commit the updated CSV, SVGs and `results.md` together.
