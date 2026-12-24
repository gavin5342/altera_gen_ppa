#!/usr/bin/env python3
"""Practical Fmax of the device of a build: the lower of the family's fastest Nios V
core (max of nios_v_{c,m,g}_fmax_mhz in docs/data/families.csv) and the Fmax of the
device's pulse_cnt trial fit (practical_fmax_mhz in pulse_cnt_<device>/synth/build.tcl).
Where the family has no Nios V figure (MAX V), it is the pulse_cnt Fmax alone.

Usage (prints MHz): practical_fmax.py <build dir, e.g. cyclone5_proj/multi_adder_5cefa4>
Standard library only, so synth/build.sh can run it without the docs venv.
"""

import csv
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
CSV_PATH = REPO / "docs" / "data" / "families.csv"
PROJECT_COLUMNS = ("power_project_smallest", "power_project_largest", "fir_project_smallest", "fir_project_largest")
NIOS_V_COLUMNS = ("nios_v_c_fmax_mhz", "nios_v_m_fmax_mhz", "nios_v_g_fmax_mhz")
PULSE_CNT_RE = re.compile(r"^set practical_fmax_mhz ([0-9.]+)", re.MULTILINE)


def pulse_cnt_fmax_mhz(build_dir):
    """practical_fmax_mhz from the build.tcl of the device's pulse_cnt build."""
    device = build_dir.name.rsplit("_", 1)[1]
    path = build_dir.parent / f"pulse_cnt_{device}" / "synth" / "build.tcl"
    match = PULSE_CNT_RE.search(path.read_text()) if path.exists() else None
    if not match:
        sys.exit(f"set practical_fmax_mhz not found in {path}")
    return float(match.group(1))


def nios_v_fmax_mhz(build_dir):
    """Fastest Nios V core of the build's family, or None if the family has no figure."""
    rel = build_dir.resolve().relative_to(REPO).as_posix()
    with CSV_PATH.open(newline="") as f:
        for row in csv.DictReader(f):
            if rel in (row[c].strip() for c in PROJECT_COLUMNS):
                values = [float(row[c]) for c in NIOS_V_COLUMNS if row[c].strip() not in ("", "n/a")]
                return max(values) if values else None
    sys.exit(f"{rel} is not a power or fir project in {CSV_PATH}")


def practical_fmax_mhz(build_dir):
    build_dir = Path(build_dir)
    pulse_cnt = pulse_cnt_fmax_mhz(build_dir)
    nios_v = nios_v_fmax_mhz(build_dir)
    return pulse_cnt if nios_v is None else min(nios_v, pulse_cnt)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    print(f"{practical_fmax_mhz(REPO / sys.argv[1]):g}")
