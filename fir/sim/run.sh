#!/usr/bin/env bash
# Compiles and runs the fir testbench in Questa, with sim/gen/ as the working directory.
# Runs the default parameters plus configurations covering: a single tap,
# filter and channel; register delay lines (2 channels); a 3-deep RAM delay
# line with non-power-of-two taps and register coefficients; a mix of
# register and RAM coefficients with logic multipliers and memories; and
# FP32 and FP16; and INT8 with 3-stage logic multipliers, coefficients loaded
# over 3 clocks and a 3-bit folded output.
# Requires QUESTA_ROOTDIR and SALT_LICENSE_SERVER (see README.md).
set -euo pipefail

: "${QUESTA_ROOTDIR:?is not set; see README.md}"
: "${SALT_LICENSE_SERVER:?is not set; see README.md}"
questa_bin="$QUESTA_ROOTDIR/bin"

cd "$(dirname "$0")"
mkdir -p gen
cd gen

[ -d work ] || "$questa_bin/vlib" work
"$questa_bin/vlog" -sv -lint -timescale 1ns/1ps ../../src/*.sv ../../tb/fir_tb.sv

runs=(
    ""
    "-gMULT_WIDTH=8 -gNUM_TAPS=1 -gNUM_FILTERS=1 -gNUM_CHANNELS=1"
    "-gMULT_WIDTH=12 -gNUM_TAPS=3 -gNUM_FILTERS=3 -gNUM_CHANNELS=2"
    "-gMULT_WIDTH=9 -gNUM_TAPS=5 -gNUM_FILTERS=3 -gNUM_CHANNELS=3 -gNUM_COEF_REG_FILTERS=3"
    "-gMULT_WIDTH=27 -gNUM_TAPS=6 -gNUM_FILTERS=4 -gNUM_CHANNELS=7 -gNUM_COEF_REG_FILTERS=1 -gNUM_LOGIC_RAM_FILTERS=2 -gNUM_LOGIC_MULT_FILTERS=1"
    "-gDATA_TYPE=\"FP32\" -gNUM_TAPS=6 -gNUM_FILTERS=2 -gNUM_CHANNELS=5"
    "-gDATA_TYPE=\"FP16\" -gNUM_TAPS=7 -gNUM_FILTERS=3 -gNUM_CHANNELS=8 -gNUM_LOGIC_MULT_FILTERS=1"
    "-gMULT_WIDTH=8 -gNUM_TAPS=4 -gNUM_FILTERS=3 -gNUM_CHANNELS=6 -gNUM_COEF_REG_FILTERS=1 -gNUM_LOGIC_MULT_FILTERS=2 -gLOGIC_MUL_LATENCY=3 -gCOEF_LOAD_CLOCKS=3 -gOUT_WIDTH=3"
)

: > sim.log
for params in "${runs[@]}"; do
    # shellcheck disable=SC2086
    eval "\"$questa_bin/vsim\" -c $params fir_tb -do \"run -all; quit -f\"" | tee -a sim.log
done

[ "$(grep -c "TEST PASSED" sim.log)" -eq "${#runs[@]}" ]
