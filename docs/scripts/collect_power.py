#!/usr/bin/env python3
"""Copy power from Quartus Power Analyzer reports into docs/data/families.csv.

For each family whose `power_project` column names a project directory (relative
to the repository root), reads <project>/synth/gen/output_files/<name>.pow.summary
and <name>.pow.rpt and writes:
  - total_power_smallest_mw: Total Thermal Power Dissipation
  - static_power_smallest_uw: sum over supplies of static current x supply voltage
    (VCCINT from "Current Drawn from Voltage Supply", VCCIO from
    "VCCIO Supply Current Drawn by Voltage")
Build the project first (synth/build.sh), then run:
    .venv/bin/python docs/scripts/collect_power.py
    .venv/bin/python docs/scripts/gen_results.py
"""

import csv
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
CSV_PATH = REPO / "docs" / "data" / "families.csv"

TOTAL_RE = re.compile(r"^Total Thermal Power Dissipation : ([0-9.]+) mW$", re.MULTILINE)
SUPPLY_VOLTAGE_RE = re.compile(r"^;\s+(VCC\w+)\s+;\s+([0-9.]+) V\s+;", re.MULTILINE)
# Rows of the supply current tables: name ; total ; dynamic ; static ; minimum
VCCINT_CURRENT_RE = re.compile(r"^; (VCCINT)\s+; [0-9.]+ mA\s+; [0-9.]+ mA\s+; ([0-9.]+) mA\s+;", re.MULTILINE)
VCCIO_CURRENT_RE = re.compile(r"^; ([0-9.]+)V\s+; [0-9.]+ mA\s+; [0-9.]+ mA\s+; ([0-9.]+) mA\s+;", re.MULTILINE)


def read_report(project_dir, suffix):
    path = project_dir / "synth" / "gen" / "output_files" / f"{project_dir.name}.{suffix}"
    if not path.exists():
        sys.exit(f"{path} not found: run {project_dir.relative_to(REPO)}/synth/build.sh first")
    return path, path.read_text()


def total_power_mw(project_dir):
    path, text = read_report(project_dir, "pow.summary")
    match = TOTAL_RE.search(text)
    if not match:
        sys.exit(f"Total Thermal Power Dissipation not found in {path}")
    return float(match.group(1))


def static_power_uw(project_dir):
    path, text = read_report(project_dir, "pow.rpt")
    voltages = {name: float(v) for name, v in SUPPLY_VOLTAGE_RE.findall(text)}
    vccint = VCCINT_CURRENT_RE.findall(text)
    vccio = VCCIO_CURRENT_RE.findall(text)
    if len(vccint) != 1 or "VCCINT" not in voltages or not vccio:
        sys.exit(f"Supply current tables not found in {path}")
    power_mw = float(vccint[0][1]) * voltages["VCCINT"]
    power_mw += sum(float(ma) * float(v) for v, ma in vccio)
    return power_mw * 1e3


def main():
    with CSV_PATH.open(newline="") as f:
        reader = csv.DictReader(f)
        fields = reader.fieldnames
        rows = list(reader)
    for row in rows:
        project = row["power_project"].strip()
        if not project:
            continue
        total = total_power_mw(REPO / project)
        static = static_power_uw(REPO / project)
        row["total_power_smallest_mw"] = f"{total:g}"
        row["static_power_smallest_uw"] = f"{static:.0f}"
        print(f"{row['family']}: {project} total {total:g} mW, static {static:.0f} uW")
    with CSV_PATH.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fields, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    main()
