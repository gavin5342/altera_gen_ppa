#!/usr/bin/env bash
# Compiles and runs the multi_adder testbench in Questa, with sim/gen/ as the working directory.
# Runs the default parameters, the smallest legal configuration, a wider one, and
# one that drives only some adders to pins, with and without pipeline registers.
# Requires QUESTA_ROOTDIR and SALT_LICENSE_SERVER (see README.md).
set -euo pipefail

: "${QUESTA_ROOTDIR:?is not set; see README.md}"
: "${SALT_LICENSE_SERVER:?is not set; see README.md}"
questa_bin="$QUESTA_ROOTDIR/bin"

cd "$(dirname "$0")"
mkdir -p gen
cd gen

[ -d work ] || "$questa_bin/vlib" work
"$questa_bin/vlog" -sv -lint -timescale 1ns/1ps ../../src/multi_adder.sv ../../tb/multi_adder_tb.sv

: > sim.log
for params in "" "-gWIDTH=2 -gNUM_ADDERS=1" "-gWIDTH=10 -gNUM_ADDERS=5" "-gWIDTH=8 -gNUM_ADDERS=20 -gNUM_OUTPUTS=3" \
              "-gWIDTH=8 -gNUM_ADDERS=20 -gNUM_OUTPUTS=3 -gPIPE_INTERVAL=4" "-gWIDTH=4 -gNUM_ADDERS=6 -gPIPE_INTERVAL=1"; do
    # shellcheck disable=SC2086
    "$questa_bin/vsim" -c $params multi_adder_tb -do "run -all; quit -f" | tee -a sim.log
done

[ "$(grep -c "TEST PASSED" sim.log)" -eq 6 ]
