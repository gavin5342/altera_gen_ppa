# Reports clocks and per-domain worst slack for multi_adder_5m2210.
# Run from synth/gen/ with: quartus_sta -t ../sta_report.tcl

project_open multi_adder_5m2210
create_timing_netlist
read_sdc
update_timing_netlist

puts "CLOCKS: [get_collection_size [get_clocks]]"
foreach_in_collection c [get_clocks] {
    puts [format "  %-20s %8.3f ns" [get_clock_info -name $c] [get_clock_info -period $c]]
}

foreach op {setup hold} {
    foreach_in_collection c [get_clocks] {
        set nm [get_clock_info -name $c]
        foreach_in_collection p [get_timing_paths -$op -to_clock $nm -npaths 1 -detail summary] {
            puts [format "SLACK %-6s %-20s %8.3f ns" $op $nm [get_path_info $p -slack]]
        }
    }
}

delete_timing_netlist
project_close
