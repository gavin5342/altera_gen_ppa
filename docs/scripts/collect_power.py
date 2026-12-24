#!/usr/bin/env python3
"""Copy power and Fmax from Quartus reports into docs/data/families.csv.

For each family, the `power_project_smallest` and `power_project_largest` columns
name the multi_adder build directories (relative to the repository root) for the
smallest and largest device. For each one set, writes the matching `_smallest` /
`_largest` columns:
  - adder_fmax_*_mhz: restricted Fmax of sys_clk from <name>.sta.rpt
  - practical_fmax_*_mhz: the device's practical Fmax (see practical_fmax.py:
    the lower of the family's fastest Nios V core and the device's pulse_cnt
    Fmax), or the adder Fmax if that is lower
  - adder_total_power_{50m,100m,practical,fmax}_*_mw: Total Thermal (Quartus
    Pro: On-Chip) Power Dissipation with the clock at 50 MHz, 100 MHz, the
    practical Fmax and the adder Fmax, from <name>.{f50,f100,practical,fmax}.pow.summary
    ("n/a" where the spot clock is above the build's Fmax)
  - static_power_*_uw: static power from <name>.practical.pow.rpt. Quartus
    Lite: sum over every supply rail of static current ("Current Drawn from
    Voltage Supplies Summary") x voltage ("Operating Conditions Used", or for
    VCCIO/VCCPD the "<rail> Supply Current Drawn by Voltage" tables). Quartus
    Pro: the same from "Current Drawn per Supply" and "I/O Current Drawn per
    Supply". Agilex: Total Static Power Dissipation (Before Savings) plus the
    (negative) Static Power Dissipation Savings.
Likewise `fir_project_smallest` / `fir_project_largest` name the fir builds ("n/a"
where the family has no fir build), for:
  - fir_fmax_*_mhz and fir_total_power_{50m,100m,practical,fmax}_*_mw, as above
  - fir_ops_per_clock_*: NUM_FILTERS x (NUM_TAPS multiplies + NUM_TAPS - 1
    adds), from the parameters in <project>/synth/build.tcl
It also writes docs/data/static_vs_tj.csv: the static power, computed as for
static_power_*_uw, of each family's `power_project_largest` build with the
typical and the maximum device model at each junction temperature of
synth/static_vs_tj.sh, from <name>.static.<model>.tj<Tj>.pow.rpt.
A build that has no reports yet leaves its columns unchanged, with a warning, as
does a single missing spot-point report. A Quartus Lite power report whose sys_clk
is not at the expected clock (a stale report) stops the script.
Build the projects first (synth/build.sh <project>, and synth/static_vs_tj.sh
<project> for the largest device), then run:
    .venv/bin/python docs/scripts/collect_power.py
    .venv/bin/python docs/scripts/gen_results.py
"""

import csv
import re
import sys
from pathlib import Path

from practical_fmax import practical_fmax_mhz

REPO = Path(__file__).resolve().parents[2]
CSV_PATH = REPO / "docs" / "data" / "families.csv"
STATIC_TJ_CSV = REPO / "docs" / "data" / "static_vs_tj.csv"
STATIC_TJ_FIELDS = ["family", "project", "model", "tj_c", "static_uw"]
# Device models and junction temperatures of synth/static_vs_tj.sh.
STATIC_MODELS = ("typical", "maximum")
STATIC_TJS_C = (30, 50, 70, 85)

# The first Fmax Summary is the slowest timing corner on multi-corner devices,
# e.g. "; Slow 1200mV 85C Model Fmax Summary".
FMAX_RE = re.compile(r"^; (?:[^\n]*Model )?Fmax Summary.*?^; [0-9.]+ MHz\s+; ([0-9.]+) MHz\s+; sys_clk", re.MULTILINE | re.DOTALL)
# Quartus Lite / Quartus Pro wording; Agilex reports in W.
TOTAL_RE = re.compile(r"^Total (?:Thermal|On-Chip) Power Dissipation : ([0-9.]+) (mW|W)$", re.MULTILINE)
# Agilex: no static current per rail, only the static power before and after
# the Power Analyzer's static power savings.
AGILEX_STATIC_RE = re.compile(r"^; Total Static Power Dissipation \(Before Savings\)\s+; ([0-9.]+) W", re.MULTILINE)
AGILEX_SAVINGS_RE = re.compile(r"^; Static Power Dissipation Savings\s+; (-?[0-9.]+) W", re.MULTILINE)
SUPPLY_VOLTAGE_RE = re.compile(r"^;\s+(VCC\w*)\s+;\s+([0-9.]+) V\s+;", re.MULTILINE)
# Current table rows: name ; total ; dynamic ; static ; minimum (mA)
CURRENT_ROW = r"^; ({name})\s+; [0-9.]+ mA\s+; [0-9.]+ mA\s+; ([0-9.]+) mA\s+;"
VOLTAGE_ROW_RE = re.compile(r"^; ([0-9.]+)V\s+; [0-9.]+ mA\s+; [0-9.]+ mA\s+; ([0-9.]+) mA\s+;", re.MULTILINE)
PARAMETERS_RE = re.compile(r"^set parameters \{([^}]*)\}", re.MULTILINE)
SUPPLIES_TABLE_RE = re.compile(r"^; Current Drawn from Voltage Supplies Summary.*?\n\n", re.MULTILINE | re.DOTALL)
# Quartus Pro: "Current Drawn per Supply" rows are name ; total ; dynamic ;
# standby ; static, and "I/O Current Drawn per Supply" rows name ; voltage ;
# total ; dynamic ; standby ; static.
PRO_SUPPLIES_TABLE_RE = re.compile(r"^; Current Drawn per Supply .*?\n\n", re.MULTILINE | re.DOTALL)
PRO_ROW_RE = re.compile(r"^; (VCC\w*)\s+; [0-9.]+ mA\s+; [0-9.]+ mA\s+; [0-9.]+ mA\s+; ([0-9.]+) mA\s+;", re.MULTILINE)
PRO_IO_TABLE_RE = re.compile(r"^; I/O Current Drawn per Supply .*?\n\n", re.MULTILINE | re.DOTALL)
PRO_IO_ROW_RE = re.compile(r"^; (VCC\w*)\s+; ([0-9.]+)V\s+; [0-9.]+ mA\s+; [0-9.]+ mA\s+; [0-9.]+ mA\s+; ([0-9.]+) mA\s+;", re.MULTILINE)


# Quartus Lite "Clock Domain" table row: clock ; frequency (MHz) ; ...
POWER_CLOCK_RE = re.compile(r"^; sys_clk\s+; ([0-9.]+)\s+;", re.MULTILINE)


class NotBuilt(Exception):
    pass


def read_report(project_dir, suffix):
    path = project_dir / "synth" / "gen" / "output_files" / f"{project_dir.name}.{suffix}"
    if not path.exists():
        raise NotBuilt(f"{path} not found: run synth/build.sh {project_dir.relative_to(REPO)}")
    return path, path.read_text()


def fmax_mhz(project_dir):
    path, text = read_report(project_dir, "sta.rpt")
    match = FMAX_RE.search(text)
    if not match:
        sys.exit(f"sys_clk Fmax not found in {path}")
    return float(match.group(1))


def total_power_mw(project_dir, suffix="pow.summary"):
    path, text = read_report(project_dir, suffix)
    match = TOTAL_RE.search(text)
    if not match:
        sys.exit(f"Total Thermal Power Dissipation not found in {path}")
    return float(match.group(1)) * (1e3 if match.group(2) == "W" else 1.0)


def by_voltage_table(text, rail):
    """Static current per voltage from "<rail> Supply Current Drawn by Voltage"."""
    match = re.search(rf"^; {rail} Supply Current Drawn by Voltage.*?\n\n", text, re.MULTILINE | re.DOTALL)
    if not match:
        return None
    return VOLTAGE_ROW_RE.findall(match.group(0))


def static_power_uw(project_dir, suffix="pow.rpt"):
    path, text = read_report(project_dir, suffix)
    agilex_static = AGILEX_STATIC_RE.search(text)
    if agilex_static:
        savings = AGILEX_SAVINGS_RE.search(text)
        return (float(agilex_static.group(1)) + (float(savings.group(1)) if savings else 0.0)) * 1e6
    voltages = {name: float(v) for name, v in SUPPLY_VOLTAGE_RE.findall(text)}
    pro_table = PRO_SUPPLIES_TABLE_RE.search(text)
    if pro_table:
        power_mw = 0.0
        for rail, static_ma in PRO_ROW_RE.findall(pro_table.group(0)):
            if rail not in voltages:
                sys.exit(f"No voltage for supply {rail} in {path}")
            power_mw += float(static_ma) * voltages[rail]
        io_table = PRO_IO_TABLE_RE.search(text)
        if io_table:
            power_mw += sum(float(v) * float(ma) for _, v, ma in PRO_IO_ROW_RE.findall(io_table.group(0)))
        return power_mw * 1e3
    table = SUPPLIES_TABLE_RE.search(text)
    rows = re.findall(CURRENT_ROW.format(name=r"VCC\w*"), table.group(0), re.MULTILINE) if table else []
    if not rows:
        sys.exit(f"Current Drawn from Voltage Supplies Summary not found in {path}")
    power_mw = 0.0
    for rail, static_ma in rows:
        if rail in voltages:
            power_mw += float(static_ma) * voltages[rail]
        else:
            per_voltage = by_voltage_table(text, rail)
            if per_voltage is None:
                sys.exit(f"No voltage for supply {rail} in {path}")
            power_mw += sum(float(v) * float(ma) for v, ma in per_voltage)
    return power_mw * 1e3



def fir_ops_per_clock(project_dir):
    path = project_dir / "synth" / "build.tcl"
    match = PARAMETERS_RE.search(path.read_text())
    if not match:
        sys.exit(f"set parameters not found in {path}")
    words = match.group(1).split()
    params = dict(zip(words[::2], words[1::2]))
    taps, filters = int(params["NUM_TAPS"]), int(params["NUM_FILTERS"])
    return filters * (2 * taps - 1)


def check_power_clock(project_dir, suffix, expected_mhz):
    """Fail if a Quartus Lite power report ran sys_clk at another frequency (a stale
    report); Quartus Pro reports do not list clock frequencies, so they are not checked."""
    path, text = read_report(project_dir, suffix)
    match = POWER_CLOCK_RE.search(text)
    # build.sh rounds the period up to whole ps, so the clock may be slightly slower.
    if match and not expected_mhz * 0.995 <= float(match.group(1)) <= expected_mhz * 1.0001:
        sys.exit(f"{path} has sys_clk at {match.group(1)} MHz, not {expected_mhz:g} MHz: "
                 f"run synth/build.sh --power-only {project_dir.relative_to(REPO)}")


# Power runs of synth/build.sh other than at Fmax: CSV column label, report
# label, and clock in MHz (None: the device's practical Fmax).
SPOTS = (("50m", "f50", 50.0), ("100m", "f100", 100.0), ("practical", "practical", None))


def collect_power_points(row, size, project, prefix, fmax):
    """<prefix>_total_power_{50m,100m,practical,fmax}_<size>_mw. A spot clock above
    the build's Fmax is n/a; the practical run is clamped to Fmax as in build.sh."""
    total_fmax = total_power_mw(REPO / project, "fmax.pow.summary")
    row[f"{prefix}_total_power_fmax_{size}_mw"] = f"{total_fmax:g}"
    printed = [f"{total_fmax:g} mW at Fmax"]
    for column, label, mhz in SPOTS:
        key = f"{prefix}_total_power_{column}_{size}_mw"
        if mhz is None:
            mhz = min(practical_fmax_mhz(REPO / project), fmax)
        elif mhz > fmax:
            row[key] = "n/a"
            continue
        try:
            check_power_clock(REPO / project, f"{label}.pow.rpt", mhz)
            total = total_power_mw(REPO / project, f"{label}.pow.summary")
        except NotBuilt as e:
            print(f"warning: {row['family']} {size}: {e}; {key} left unchanged", file=sys.stderr)
            continue
        row[key] = f"{total:g}"
        printed.append(f"{total:g} mW at {mhz:g} MHz")
    return printed


def collect_adder(row, size, project):
    fmax = fmax_mhz(REPO / project)
    practical = min(practical_fmax_mhz(REPO / project), fmax)
    row[f"practical_fmax_{size}_mhz"] = f"{practical:g}"
    row[f"adder_fmax_{size}_mhz"] = f"{fmax:g}"
    printed = collect_power_points(row, size, project, "adder", fmax)
    static = static_power_uw(REPO / project, "practical.pow.rpt")
    row[f"static_power_{size}_uw"] = f"{static:.0f}"
    print(f"{row['family']} {size}: {project} Fmax {fmax:g} MHz, static {static:.0f} uW, total "
          + ", ".join(printed))


def collect_fir(row, size, project):
    fmax = fmax_mhz(REPO / project)
    ops = fir_ops_per_clock(REPO / project)
    row[f"fir_fmax_{size}_mhz"] = f"{fmax:g}"
    row[f"fir_ops_per_clock_{size}"] = str(ops)
    printed = collect_power_points(row, size, project, "fir", fmax)
    print(f"{row['family']} {size}: {project} Fmax {fmax:g} MHz, {ops} ops per clock, total "
          + ", ".join(printed))


def collect_static_vs_tj(families):
    """Rows of static_vs_tj.csv for each family's largest device. A family whose
    reports are missing keeps its previous rows, with a warning."""
    previous = []
    if STATIC_TJ_CSV.exists():
        with STATIC_TJ_CSV.open(newline="") as f:
            previous = list(csv.DictReader(f))
    rows = []
    for fam in families:
        project = fam["power_project_largest"].strip()
        try:
            points = [
                (model, tj, static_power_uw(REPO / project, f"static.{model}.tj{tj}.pow.rpt"))
                for model in STATIC_MODELS for tj in STATIC_TJS_C
            ]
        except NotBuilt as e:
            print(f"warning: {fam['family']} static power against Tj: {e}; "
                  f"run synth/static_vs_tj.sh {project}; left unchanged", file=sys.stderr)
            rows += [r for r in previous if r["family"] == fam["family"] and r["project"] == project]
            continue
        rows += [
            {"family": fam["family"], "project": project, "model": model, "tj_c": str(tj), "static_uw": f"{uw:.0f}"}
            for model, tj, uw in points
        ]
        print(f"{fam['family']} static power against Tj: {project} "
              + ", ".join(f"{model} {tj} C {uw:.0f} uW" for model, tj, uw in points))
    with STATIC_TJ_CSV.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=STATIC_TJ_FIELDS, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def main():
    with CSV_PATH.open(newline="") as f:
        reader = csv.DictReader(f)
        fields = reader.fieldnames
        rows = list(reader)
    collect_static_vs_tj(rows)
    for row in rows:
        for size in ("smallest", "largest"):
            for column, collect in (("power_project", collect_adder), ("fir_project", collect_fir)):
                project = row[f"{column}_{size}"].strip()
                if not project or project == "n/a":
                    continue
                try:
                    collect(row, size, project)
                except NotBuilt as e:
                    print(f"warning: {row['family']} {size}: {e}; left unchanged", file=sys.stderr)
    with CSV_PATH.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fields, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    main()
