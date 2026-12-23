#!/usr/bin/env bash
# Creates the multi_adder_5m2210 Quartus project in synth/gen/, compiles it, runs the
# Power Analyzer (output_files/multi_adder_5m2210.pow.summary), and fails if
# any SDC constraint did not bind, any path is unconstrained, or any clock
# domain has negative slack.
# Requires QUARTUS_ROOTDIR (see README.md).
set -euo pipefail

: "${QUARTUS_ROOTDIR:?is not set; see README.md}"
quartus_bin="$QUARTUS_ROOTDIR/bin"

cd "$(dirname "$0")"
mkdir -p gen
cd gen

"$quartus_bin/quartus_sh" -t ../create_project.tcl
"$quartus_bin/quartus_sh" --flow compile multi_adder_5m2210 2>&1 | tee compile.log
"$quartus_bin/quartus_sta" -t ../sta_report.tcl 2>&1 | tee sta_report.log
"$quartus_bin/quartus_pow" multi_adder_5m2210 2>&1 | tee power.log

fail=0
check_zero() {
    local pattern=$1 desc=$2 n
    n=$(cat compile.log sta_report.log | grep -cE "$pattern" || true)
    if [ "$n" -ne 0 ]; then
        echo "FAIL: $n message(s): $desc"
        fail=1
    fi
}
check_zero 'could not be matched|contains zero objects' 'SDC filter matched nothing'
check_zero 'Ignored create_clock' 'create_clock ignored'
check_zero '332049|332174' 'constraint ignored or clock declared twice'
check_zero '^SLACK +[a-z]+ +[^ ]+ +-' 'negative slack'

ucp=$(awk '/^; Unconstrained Paths Summary/ {f = 1} f && /^$/ {exit} f' output_files/multi_adder_5m2210.sta.rpt)
if [ -z "$ucp" ] || echo "$ucp" | grep -qE '; [1-9][0-9]* +;'; then
    echo "FAIL: unconstrained paths, or summary not found in multi_adder_5m2210.sta.rpt"
    echo "$ucp"
    fail=1
fi

if [ "$fail" -ne 0 ]; then
    exit 1
fi
echo "Build passed: constraints bound, no unconstrained paths, no negative slack."
