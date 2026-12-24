#!/usr/bin/env bash
# Static power against junction temperature for one compiled build, e.g.
#   synth/static_vs_tj.sh cyclone4e_proj/multi_adder_ep4ce115
# Reruns the Power Analyzer on the build's existing compile (synth/build.sh
# first) with the typical and the maximum device model, each at Tj = 30, 50, 70
# and 85 C, and writes
#   output_files/<build>.static.<typical|maximum>.tj<Tj>.pow.{rpt,summary}
# docs/scripts/collect_power.py reads the static power from them. The clock is
# the one of the build's practical Fmax power run, as for the static power of
# the family table, and toggle rates are set as in build.sh (power_input.tcl).
# The build's .qsf and its fit-clock power reports are restored afterwards, so
# the build's other results are unchanged.
#
# Requires QUARTUS_ROOTDIR (setup_env.sh or setup_env_pro.sh, by family).
set -euo pipefail

if [ $# -ne 1 ] || [ ! -f "$1/synth/build.tcl" ]; then
    echo "usage: $0 <build dir containing synth/build.tcl>" >&2
    exit 2
fi
: "${QUARTUS_ROOTDIR:?is not set; see README.md}"
quartus_bin="$QUARTUS_ROOTDIR/bin"

synth_dir=$(cd "$(dirname "$0")" && pwd)
root_dir=$(dirname "$synth_dir")
build_dir=$(cd "$1" && pwd)
project=$(basename "$build_dir")
cd "$build_dir/synth/gen"

sta_rpt="output_files/$project.sta.rpt"
if [ ! -f "$sta_rpt" ]; then
    echo "FAIL: no compile in $PWD; run synth/build.sh first" >&2
    exit 1
fi

# The practical Fmax clock, clamped to the build's Fmax, as in build.sh.
fmax=$(awk -F';' '/^; (.*Model )?Fmax Summary/ {f = 1} f && $4 ~ /sys_clk/ {sub(/ MHz/, "", $3); print $3 + 0; exit}' "$sta_rpt")
practical_mhz=$(python3 "$root_dir/docs/scripts/practical_fmax.py" "${build_dir#"$root_dir"/}")
period_ns=$(awk -v f="$fmax" -v p="$practical_mhz" \
    'BEGIN {m = (p < f) ? p : f; q = 1e6 / m; q = (q == int(q)) ? q : int(q) + 1; printf "%.3f", q / 1000}')

backup=$(mktemp -d)
cp "$project.qsf" "$backup/"
for ext in pow.rpt pow.summary; do
    if [ -f "output_files/$project.$ext" ]; then
        cp "output_files/$project.$ext" "$backup/"
    fi
done
restore() {
    cp "$backup/$project.qsf" .
    for ext in pow.rpt pow.summary; do
        rm -f "output_files/$project.$ext"
        if [ -f "$backup/$project.$ext" ]; then
            cp "$backup/$project.$ext" output_files/
        fi
    done
    rm -rf "$backup"
}
trap restore EXIT

"$quartus_bin/quartus_sh" -t "$synth_dir/power_input.tcl" "$project"
for model in typical maximum; do
    model_setting=$(echo "$model" | tr '[:lower:]' '[:upper:]')
    for tj in 30 50 70 85; do
        label="static.$model.tj$tj"
        echo "Power with the $model model at Tj = $tj C (sys_clk period $period_ns ns)"
        SYS_CLK_PERIOD_NS=$period_ns "$quartus_bin/quartus_pow" "$project" \
            --set=POWER_AUTO_COMPUTE_TJ=OFF --set=POWER_TJ_VALUE="$tj" \
            --set=POWER_USE_DEVICE_CHARACTERISTICS="$model_setting" > "power_$label.log" 2>&1 || {
            echo "FAIL: Power Analyzer ($label), see $PWD/power_$label.log" >&2
            exit 1
        }
        for ext in pow.rpt pow.summary; do
            mv "output_files/$project.$ext" "output_files/$project.$label.$ext"
        done
    done
done
echo "Static power against Tj written to $PWD/output_files/$project.static.*"
