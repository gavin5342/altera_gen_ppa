#!/usr/bin/env bash
# Compiles and runs the pulse_cnt testbench in Questa, with sim/gen/ as the working directory.
# Runs the testbench for WIDTH = 8 and 15 with one channel, and WIDTH = 15 with 3 channels.
# Requires QUESTA_ROOTDIR and SALT_LICENSE_SERVER (see the root README.md).
set -euo pipefail

: "${QUESTA_ROOTDIR:?is not set; see README.md}"
: "${SALT_LICENSE_SERVER:?is not set; see README.md}"
questa_bin="$QUESTA_ROOTDIR/bin"

cd "$(dirname "$0")"
mkdir -p gen
cd gen

[ -d work ] || "$questa_bin/vlib" work
"$questa_bin/vlog" -sv -lint -timescale 1ns/1ps ../../src/pulse_cnt.sv ../../tb/pulse_cnt_tb.sv
: > sim.log
for params in "-gWIDTH=8" "-gWIDTH=15" "-gWIDTH=15 -gNUM_CHANNELS=3"; do
    # shellcheck disable=SC2086
    "$questa_bin/vsim" -c $params pulse_cnt_tb -do "run -all; quit -f" | tee -a sim.log
done

[ "$(grep -c "TEST PASSED" sim.log)" -eq 3 ]
