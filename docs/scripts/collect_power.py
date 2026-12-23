#!/usr/bin/env python3
"""Copy power and Fmax from Quartus reports into docs/data/families.csv.

For each family, the `power_project_smallest` and `power_project_largest` columns
name the build directories (relative to the repository root) for the smallest and
largest device. For each one set, reads
<project>/synth/gen/output_files/<name>.pow.summary and <name>.pow.rpt and writes
the matching `_smallest` / `_largest` columns:
  - total_power_*_mw: Total Thermal Power Dissipation with the clock at 50 MHz
  - static_power_*_uw: sum over every supply rail of static current x voltage
  - adder_fmax_*_mhz: restricted Fmax of sys_clk from <name>.sta.rpt
  - total_power_fmax_*_mw: Total Thermal Power Dissipation with the clock at
    that Fmax, from <name>.fmax.pow.summary
    (static currents from "Current Drawn from Voltage Supplies Summary";
    voltages from "Operating Conditions Used", or for VCCIO/VCCPD from the
    "<rail> Supply Current Drawn by Voltage" tables)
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
TOTAL_RE = re.compile(r"^Total Thermal Power Dissipation : ([0-9.]+) mW$", re.MULTILINE)
SUPPLY_VOLTAGE_RE = re.compile(r"^;\s+(VCC\w*)\s+;\s+([0-9.]+) V\s+;", re.MULTILINE)
# Current table rows: name ; total ; dynamic ; static ; minimum (mA)
CURRENT_ROW = r"^; ({name})\s+; [0-9.]+ mA\s+; [0-9.]+ mA\s+; ([0-9.]+) mA\s+;"
VOLTAGE_ROW_RE = re.compile(r"^; ([0-9.]+)V\s+; [0-9.]+ mA\s+; [0-9.]+ mA\s+; ([0-9.]+) mA\s+;", re.MULTILINE)
SUPPLIES_TABLE_RE = re.compile(r"^; Current Drawn from Voltage Supplies Summary.*?\n\n", re.MULTILINE | re.DOTALL)


def read_report(project_dir, suffix):
    path = project_dir / "synth" / "gen" / "output_files" / f"{project_dir.name}.{suffix}"
    if not path.exists():
        sys.exit(f"{path} not found: run synth/build.sh {project_dir.relative_to(REPO)} first")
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
    return float(match.group(1))


def by_voltage_table(text, rail):
    """Static current per voltage from "<rail> Supply Current Drawn by Voltage"."""
    match = re.search(rf"^; {rail} Supply Current Drawn by Voltage.*?\n\n", text, re.MULTILINE | re.DOTALL)
    if not match:
        return None
    return VOLTAGE_ROW_RE.findall(match.group(0))


def static_power_uw(project_dir):
    path, text = read_report(project_dir, "pow.rpt")
    voltages = {name: float(v) for name, v in SUPPLY_VOLTAGE_RE.findall(text)}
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


def main():
    with CSV_PATH.open(newline="") as f:
        reader = csv.DictReader(f)
        fields = reader.fieldnames
        rows = list(reader)
    for row in rows:
        for size in ("smallest", "largest"):
            project = row[f"power_project_{size}"].strip()
            if not project:
                continue
            total = total_power_mw(REPO / project)
            static = static_power_uw(REPO / project)
            row[f"total_power_{size}_mw"] = f"{total:g}"
            row[f"static_power_{size}_uw"] = f"{static:.0f}"
            fmax = fmax_mhz(REPO / project)
            total_fmax = total_power_mw(REPO / project, "fmax.pow.summary")
            row[f"adder_fmax_{size}_mhz"] = f"{fmax:g}"
            row[f"total_power_fmax_{size}_mw"] = f"{total_fmax:g}"
            print(f"{row['family']} {size}: {project} total {total:g} mW at 50 MHz, static {static:.0f} uW, "
                  f"Fmax {fmax:g} MHz, total {total_fmax:g} mW at Fmax")
    with CSV_PATH.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fields, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    main()
