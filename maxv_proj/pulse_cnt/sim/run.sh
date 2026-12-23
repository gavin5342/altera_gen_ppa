#!/usr/bin/env bash
# Compiles and runs the pulse_cnt testbench in Questa, with sim/gen/ as the working directory.
# Requires QUESTA_ROOTDIR and SALT_LICENSE_SERVER (see README.md).
set -euo pipefail

: "${QUESTA_ROOTDIR:?is not set; see README.md}"
: "${SALT_LICENSE_SERVER:?is not set; see README.md}"
questa_bin="$QUESTA_ROOTDIR/bin"

cd "$(dirname "$0")"
mkdir -p gen
cd gen

[ -d work ] || "$questa_bin/vlib" work
"$questa_bin/vlog" -sv -lint -timescale 1ns/1ps ../../src/pulse_cnt.sv ../../tb/pulse_cnt_tb.sv
"$questa_bin/vsim" -c pulse_cnt_tb -do "run -all; quit -f" | tee sim.log

grep -q "TEST PASSED" sim.log
