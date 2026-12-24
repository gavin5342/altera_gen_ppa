#!/usr/bin/env bash
# Builds one Quartus build directory, e.g.
#   synth/build.sh maxv_proj/multi_adder_5m40
#   synth/build.sh --compile-only maxv_proj/multi_adder_5m40   # trial fits: no power runs
#   synth/build.sh --power-sim maxv_proj/multi_adder_5m40      # power from gate-level simulation
#   synth/build.sh --power-only maxv_proj/multi_adder_5m40     # rerun power on the existing compile
# The build directory is named <design>_<device>; its synth/build.tcl holds the
# device and design parameters (see create_project.tcl), and everything else
# is shared from this directory. Output goes to <build>/synth/gen/.
#
# Creates and compiles the project with the clock at the build's fit_clock_mhz
# (default 50 MHz; see create_project.tcl), and fails if any
# SDC constraint did not bind, any path is unconstrained, or any clock domain
# has negative slack in any timing corner. Then runs the Power Analyzer at:
#   output_files/<build>.fmax.pow.summary  clock at the Timing Analyzer Fmax
#                                          (slowest corner)
#   output_files/<build>.pow.summary       clock at the build's fit_clock_mhz
# and, for designs other than pulse_cnt:
#   output_files/<build>.practical.pow.summary  clock at the device's practical
#                                          Fmax (docs/scripts/practical_fmax.py),
#                                          or a copy of the .fmax reports if the
#                                          build's Fmax is lower
#   output_files/<build>.f50.pow.summary   50 MHz and 100 MHz, to compare
#   output_files/<build>.f100.pow.summary  builds at equal clocks (skipped if
#                                          above the build's Fmax)
# By default toggle rates are vectorless, from the input toggle rate in
# <design>_power.tcl if it exists (see power_input.tcl). With --power-sim, a
# design with a power testbench, <design>/tb/<design>_power_tb.sv, takes its
# toggle rates from a gate-level simulation of the fitted netlist at each
# clock (simulation/<label>.vcd). The simulation uses SDF timing where Quartus
# writes it (MAX V, Cyclone IV E); for families with only a functional netlist
# (MAX 10, Cyclone V) it is zero-delay.
#
# Requires QUARTUS_ROOTDIR, plus QUESTA_ROOTDIR and SALT_LICENSE_SERVER for
# --power-sim (see README.md).
set -euo pipefail

compile_only=0
power_only=0
power_sim=0
while [ $# -gt 1 ]; do
    case $1 in
        --compile-only) compile_only=1 ;;
        --power-only) power_only=1 ;;
        --power-sim) power_sim=1 ;;
        *) break ;;
    esac
    shift
done
if [ $# -ne 1 ] || [ ! -f "$1/synth/build.tcl" ] || [ $((compile_only + power_only)) -gt 1 ]; then
    echo "usage: $0 [--compile-only | [--power-only] [--power-sim]] <build dir containing synth/build.tcl>" >&2
    exit 2
fi

: "${QUARTUS_ROOTDIR:?is not set; see README.md}"
quartus_bin="$QUARTUS_ROOTDIR/bin"

synth_dir=$(cd "$(dirname "$0")" && pwd)
root_dir=$(dirname "$synth_dir")
build_dir=$(cd "$1" && pwd)
project=$(basename "$build_dir")
design=${project%_*}
power_tb="$root_dir/$design/tb/${design}_power_tb.sv"

if [ ! -d "$root_dir/$design/src" ]; then
    echo "FAIL: design $design (from build name $project) has no $root_dir/$design/src" >&2
    exit 1
fi
if [ "$power_sim" -eq 1 ]; then
    if [ ! -f "$power_tb" ]; then
        echo "FAIL: --power-sim needs the power testbench $power_tb" >&2
        exit 1
    fi
    : "${QUESTA_ROOTDIR:?is not set; see README.md}"
    : "${SALT_LICENSE_SERVER:?is not set; see README.md}"
    questa_bin="$QUESTA_ROOTDIR/bin"
fi

mkdir -p "$build_dir/synth/gen"
cd "$build_dir/synth/gen"

if [ "$power_only" -eq 0 ]; then
    "$quartus_bin/quartus_sh" -t "$synth_dir/create_project.tcl" "$project" "$design"
    fit_period_ns=$(cat fit_clock_period_ns.txt)
    echo "Compiling with sys_clk at $fit_period_ns ns"
    SYS_CLK_PERIOD_NS=$fit_period_ns "$quartus_bin/quartus_sh" --flow compile "$project" 2>&1 | tee compile.log
    SYS_CLK_PERIOD_NS=$fit_period_ns "$quartus_bin/quartus_sta" -t "$synth_dir/sta_report.tcl" "$project" 2>&1 \
        | tee sta_report.log
elif [ ! -f "output_files/$project.sta.rpt" ]; then
    echo "FAIL: --power-only needs an existing compile in $PWD" >&2
    exit 1
fi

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

sta_rpt="output_files/$project.sta.rpt"
ucp=$(awk '/^; Unconstrained Paths Summary/ {f = 1} f && /^$/ {exit} f' "$sta_rpt")
if [ -z "$ucp" ] || echo "$ucp" | grep -qE '; [1-9][0-9]* +;'; then
    echo "FAIL: unconstrained paths, or summary not found in $sta_rpt"
    echo "$ucp"
    fail=1
fi

if [ "$fail" -ne 0 ]; then
    exit 1
fi
echo "Build passed: constraints bound, no unconstrained paths, no negative slack."
if [ "$compile_only" -ne 0 ]; then
    exit 0
fi

# Restricted Fmax of sys_clk from the first Fmax Summary, which is the slowest
# corner on multi-corner devices ("; Slow 1200mV 85C Model Fmax Summary"), e.g.
# "; 118.34 MHz ; 118.34 MHz ; sys_clk ;"
fmax=$(awk -F';' '/^; (.*Model )?Fmax Summary/ {f = 1} f && $4 ~ /sys_clk/ {sub(/ MHz/, "", $3); print $3 + 0; exit}' "$sta_rpt")
if [ -z "$fmax" ]; then
    echo "FAIL: sys_clk Fmax not found in $sta_rpt"
    exit 1
fi
# Rounded up to whole ps so the simulated clock never exceeds Fmax.
fmax_period_ps=$(awk -v f="$fmax" 'BEGIN {p = 1e6 / f; printf "%d", (p == int(p)) ? p : int(p) + 1}')

if [ "$power_sim" -eq 1 ]; then
    # Gate-level netlist with SDF timing, compiled once for both power runs.
    # Without --functional=off, quartus_eda writes only a functional netlist
    # once the power runs have changed the .qsf. Families without timing
    # netlists fall back to functional (warning 10905).
    rm -f simulation/*.vo simulation/*.sdo
    "$quartus_bin/quartus_eda" "$project" --simulation --tool=questa_oem --format=verilog \
        --output_directory=simulation --glitch_filtering=on --functional=off 2>&1 | tee eda.log
    (
        cd simulation
        rm -rf atoms work
        "$questa_bin/vlib" atoms
        mapfile -t sim_libs < ../sim_atoms.txt
        "$questa_bin/vlog" -quiet -work atoms "${sim_libs[@]}"
        "$questa_bin/vlib" work
        "$questa_bin/vlog" -quiet -timescale 1ns/1ps "$project.vo"
        "$questa_bin/vlog" -quiet -sv -lint -timescale 1ns/1ps "$power_tb"
    ) 2>&1 | tee power_sim_compile.log
fi

# The power testbench holds the clock for this long so the netlist settles;
# the Power Analyzer ignores the VCD before it.
settle_ps=100000

# run_power <label> <clock period in ps>: writes output_files/$project.pow.*
run_power() {
    local label=$1 period_ps=$2 period_ns
    period_ns=$(awk -v p="$period_ps" 'BEGIN {printf "%.3f", p / 1000}')
    if [ "$power_sim" -eq 1 ]; then
        local sdf_opt=()
        if [ -f "simulation/${project}_v.sdo" ]; then
            sdf_opt=(-sdftyp "/${design}_power_tb/dut=${project}_v.sdo")
        fi
        # +acc keeps every netlist wire visible so the VCD covers all nodes;
        # +initreg+0 starts every register at 0, as some families' simulation
        # models start at X, which would take NUM_ADDERS clocks to flush out;
        # +notimingchecks avoids X from data_i, whose input path is not timed.
        (
            cd simulation
            # shellcheck disable=SC2046
            "$questa_bin/vsim" -c -t 1ps -voptargs="+acc +initreg+0" -L atoms +notimingchecks -onfinish stop \
                "${sdf_opt[@]}" \
                -f ../vsim_generics.f -gCLK_PERIOD_PS="$period_ps" -gSETTLE_PS="$settle_ps" "${design}_power_tb" \
                -do "vcd file $label.vcd; vcd add /${design}_power_tb/dut/*; run -all; quit -f"
        ) 2>&1 | tee "power_sim_$label.log"
        if ! grep -q '^# Errors: 0,' "power_sim_$label.log"; then
            echo "FAIL: gate-level power simulation ($label) reported errors"
            exit 1
        fi
        "$quartus_bin/quartus_sh" -t "$synth_dir/power_input.tcl" "$project" \
            "simulation/$label.vcd" "$((settle_ps / 1000))"
    else
        "$quartus_bin/quartus_sh" -t "$synth_dir/power_input.tcl" "$project"
    fi
    SYS_CLK_PERIOD_NS=$period_ns "$quartus_bin/quartus_pow" "$project" 2>&1 | tee "power_$label.log"
    if [ "$power_sim" -eq 1 ]; then
        # Toggle rates must come from the VCD, not vectorless estimation (a few
        # nodes outside the simulation netlist, such as Cyclone IV configuration
        # pins, round to 0.0%), and the simulation must not sit in unknown (X)
        # states.
        if ! grep -qE '^; +-- Number of signals with Toggle Rate from Vectorless estimation +; [0-9]+ \(0\.0%\)' \
                "output_files/$project.pow.rpt"; then
            echo "FAIL: power ($label): some toggle rates are not from the simulation VCD"
            exit 1
        fi
        if ! grep -qE '^; +-- Simulation time nodes in unknown state +; 0\.[0-9]%' \
                "output_files/$project.pow.rpt"; then
            echo "FAIL: power ($label): 1% or more of the simulation time is in unknown states"
            exit 1
        fi
    fi
}

echo "Power at Fmax: $fmax MHz (period $fmax_period_ps ps)"
run_power fmax "$fmax_period_ps"
for ext in pow.summary pow.rpt; do
    mv "output_files/$project.$ext" "output_files/$project.fmax.$ext"
done

# The practical Fmax of the device (docs/scripts/practical_fmax.py): the lower
# of the family's fastest Nios V core and the device's pulse_cnt trial-fit Fmax.
# A build slower than that is estimated at its own Fmax instead; pulse_cnt
# itself runs at its fit clock.
if [ "$design" != pulse_cnt ]; then
    if ! practical_mhz=$(python3 "$root_dir/docs/scripts/practical_fmax.py" "${build_dir#"$root_dir"/}"); then
        echo "FAIL: no practical Fmax for $project" >&2
        exit 1
    fi
    practical_period_ps=$(awk -v f="$practical_mhz" 'BEGIN {p = 1e6 / f; printf "%d", (p == int(p)) ? p : int(p) + 1}')
    if [ "$practical_period_ps" -le "$fmax_period_ps" ]; then
        echo "Power at the practical Fmax: the build's Fmax, $fmax MHz, is below the practical $practical_mhz MHz"
        for ext in pow.summary pow.rpt; do
            cp "output_files/$project.fmax.$ext" "output_files/$project.practical.$ext"
        done
    else
        echo "Power at the practical Fmax: $practical_mhz MHz (period $practical_period_ps ps)"
        run_power practical "$practical_period_ps"
        for ext in pow.summary pow.rpt; do
            mv "output_files/$project.$ext" "output_files/$project.practical.$ext"
        done
    fi

    for spot_mhz in 50 100; do
        spot_period_ps=$((1000000 / spot_mhz))
        if [ "$spot_period_ps" -lt "$fmax_period_ps" ]; then
            echo "Power at $spot_mhz MHz: skipped, above the build's Fmax of $fmax MHz"
            rm -f "output_files/$project.f$spot_mhz.pow.summary" "output_files/$project.f$spot_mhz.pow.rpt"
            continue
        fi
        echo "Power at $spot_mhz MHz (period $spot_period_ps ps)"
        run_power "f$spot_mhz" "$spot_period_ps"
        for ext in pow.summary pow.rpt; do
            mv "output_files/$project.$ext" "output_files/$project.f$spot_mhz.$ext"
        done
    done
fi

fit_period_ps=$(awk -v p="$(cat fit_clock_period_ns.txt)" 'BEGIN {printf "%d", p * 1000 + 0.5}')
echo "Power at the fit clock (period $fit_period_ps ps)"
run_power fit "$fit_period_ps"
