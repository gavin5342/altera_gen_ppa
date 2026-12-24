#!/usr/bin/env python3
"""Copy power and Fmax from Quartus reports into docs/data/families.csv.

For each family, the `power_project_smallest` and `power_project_largest` columns
name the build directories (relative to the repository root) for the smallest and
largest device. For each one set, writes the matching `_smallest` / `_largest`
columns:
  - practical_fmax_*_mhz: the device's practical Fmax, the lower of
    practical_fmax_mhz in the build.tcl of pulse_cnt_<device> in the same
    family directory and the adder Fmax below
  - total_power_*_mw: Total Thermal (Quartus Pro: On-Chip) Power Dissipation
    with the clock at the practical Fmax, from <name>.practical.pow.summary
  - static_power_*_uw: static power from <name>.practical.pow.rpt. Quartus
    Lite: sum over every supply rail of static current ("Current Drawn from
    Voltage Supplies Summary") x voltage ("Operating Conditions Used", or for
    VCCIO/VCCPD the "<rail> Supply Current Drawn by Voltage" tables). Quartus
    Pro: the same from "Current Drawn per Supply" and "I/O Current Drawn per
    Supply". Agilex: Total Static Power Dissipation (Before Savings) plus the
    (negative) Static Power Dissipation Savings.
  - adder_fmax_*_mhz: restricted Fmax of sys_clk from <name>.sta.rpt
  - total_power_fmax_*_mw: total power as above with the clock at that Fmax,
    from <name>.fmax.pow.summary
Likewise `fir_project_smallest` / `fir_project_largest` name the fir builds ("n/a"
where the family has no fir build), for:
  - fir_fmax_*_mhz and fir_total_power_fmax_*_mw, as above
  - fir_ops_per_clock_*: NUM_FILTERS x (NUM_TAPS multiplies + NUM_TAPS - 1
    adds), from the parameters in <project>/synth/build.tcl
A build that has no reports yet leaves its columns unchanged, with a warning.
Build the projects first (synth/build.sh <project>), then run:
    .venv/bin/python docs/scripts/collect_power.py
    .venv/bin/python docs/scripts/gen_results.py
"""

import csv
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
CSV_PATH = REPO / "docs" / "data" / "families.csv"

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


PRACTICAL_RE = re.compile(r"^set practical_fmax_mhz ([0-9.]+)", re.MULTILINE)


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


def practical_fmax_mhz(project_dir):
    """practical_fmax_mhz from the build.tcl of the device's pulse_cnt build."""
    device = project_dir.name.rsplit("_", 1)[1]
    path = project_dir.parent / f"pulse_cnt_{device}" / "synth" / "build.tcl"
    match = PRACTICAL_RE.search(path.read_text()) if path.exists() else None
    if not match:
        sys.exit(f"set practical_fmax_mhz not found in {path}")
    return float(match.group(1))


def fir_ops_per_clock(project_dir):
    path = project_dir / "synth" / "build.tcl"
    match = PARAMETERS_RE.search(path.read_text())
    if not match:
        sys.exit(f"set parameters not found in {path}")
    words = match.group(1).split()
    params = dict(zip(words[::2], words[1::2]))
    taps, filters = int(params["NUM_TAPS"]), int(params["NUM_FILTERS"])
    return filters * (2 * taps - 1)


def collect_adder(row, size, project):
    fmax = fmax_mhz(REPO / project)
    practical = min(practical_fmax_mhz(REPO / project), fmax)
    row[f"practical_fmax_{size}_mhz"] = f"{practical:g}"
    total = total_power_mw(REPO / project, "practical.pow.summary")
    static = static_power_uw(REPO / project, "practical.pow.rpt")
    total_fmax = total_power_mw(REPO / project, "fmax.pow.summary")
    row[f"total_power_{size}_mw"] = f"{total:g}"
    row[f"static_power_{size}_uw"] = f"{static:.0f}"
    row[f"adder_fmax_{size}_mhz"] = f"{fmax:g}"
    row[f"total_power_fmax_{size}_mw"] = f"{total_fmax:g}"
    print(f"{row['family']} {size}: {project} total {total:g} mW at the practical Fmax ({practical:g} MHz), "
          f"static {static:.0f} uW, Fmax {fmax:g} MHz, total {total_fmax:g} mW at Fmax")


def collect_fir(row, size, project):
    fmax = fmax_mhz(REPO / project)
    total_fmax = total_power_mw(REPO / project, "fmax.pow.summary")
    ops = fir_ops_per_clock(REPO / project)
    row[f"fir_fmax_{size}_mhz"] = f"{fmax:g}"
    row[f"fir_total_power_fmax_{size}_mw"] = f"{total_fmax:g}"
    row[f"fir_ops_per_clock_{size}"] = str(ops)
    print(f"{row['family']} {size}: {project} Fmax {fmax:g} MHz, {ops} ops per clock, "
          f"total {total_fmax:g} mW at Fmax")


def main():
    with CSV_PATH.open(newline="") as f:
        reader = csv.DictReader(f)
        fields = reader.fieldnames
        rows = list(reader)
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
