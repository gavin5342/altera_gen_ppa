# MULTI ADDER — Agilex 5 A5EC065 build
Quartus Prime Pro build of [`multi_adder`](../../multi_adder/) for the Agilex 5 E-Series group A device in this study, the largest die at the fastest speed grade. The functional specification, RTL, testbench and simulation are in [`multi_adder/`](../../multi_adder/); this directory holds only the build settings.

## Target device and parameters
A5EC065AB23AE1V with `WIDTH` = 8, `NUM_ADDERS` = 44440, `NUM_OUTPUTS` = 16 (set in `synth/build.tcl`). The requested A5EA013AM16AE1S does not exist (see [`agilex5_proj/AGENTS.md`](../AGENTS.md)); speed grade 1 is offered only on the larger group A dies, as SmartVID parts. This uses 177,763 of 222,400 ALMs (80%) and 22,234 of the 22,240 LABs.

An 8-bit adder takes 4 ALMs, and the Fitter places two adders in each 10-ALM LAB, so the LAB count is the limit and ALM use stops at about 80%. Trials with 44480 and 44474 adders needed 22,243 and 22,242 LABs; 44440 leaves a margin of a few LABs, because each trial of this device takes about 20 minutes. Only the last 16 adders drive pins.

The embedded RAM and DSP blocks are not used.

## Build
From the repository root run `source setup_env_pro.sh`, then `synth/build.sh agilex5_proj/multi_adder_a5ec065`. Agilex 5 needs Quartus Prime Pro, so `QUARTUS_ROOTDIR` must point at the Pro install. See [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`multi_adder.sdc`](../../synth/multi_adder.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `multi_adder_a5ec065` in `synth/gen/`, compiles it with the clock at 670 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/multi_adder_a5ec065.fmax.pow.summary`: 25.217 W), at the device's practical Fmax of 358 MHz (`.practical.pow.summary`: 13.940 W; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`.f50.pow.summary`, `.f100.pow.summary`: 3.791 W, 5.397 W) and at the fit clock (`.pow.summary`: 24.481 W). These include the SmartVID savings the Power Analyzer reports for this `V` part (0.29-0.53 W). Every input toggles on 50% of the clocks to match random `data_i` ([`multi_adder_power.tcl`](../../synth/multi_adder_power.tcl)), but Quartus Prime Pro 26.3 has no vectorless estimation for Agilex 5 ("Use vectorless estimation" is Off in the power report), so that rate does not propagate into the design. Instead every internal node takes the default toggle rate, which `multi_adder_power.tcl` sets to 50% for Agilex 3 and Agilex 5 in place of the Quartus 12.5%: vectorless estimation of `multi_adder` averages 49.4-50.6% of the clock on the families that have it (see [`agilex5_proj/AGENTS.md`](../AGENTS.md)). The programming file is `synth/gen/output_files/multi_adder_a5ec065.sof`; the Assembler does not write it until the pin locations and the SmartVID power management settings (PMBus) are assigned.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

`data_i` and `msb_o` are false paths in [`multi_adder.sdc`](../../synth/multi_adder.sdc): they only feed and observe the adders in this benchmark, so Fmax is set by the register-to-register adder paths. The build reports 692.04 MHz at the slowest corner. That is a device limit, the minimum pulse width of the core registers at speed grade 1; the adder paths themselves reach 942.51 MHz unrestricted.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 800 MHz reached 692.52 MHz restricted (957.85 MHz unrestricted), so `fit_clock_mhz` is set to 670 MHz, which the build meets with no negative slack. The restriction comes from the core registers, not the `sys_clk` pin, so a true differential clock would not raise it; `sys_clk` stays a 1.8-V LVCMOS pin. Utilization does not limit the reported Fmax, which is at the device limit.

## Pins
All pins use the 1.8-V LVCMOS I/O standard, set for Agilex 5 by [`create_project.tcl`](../../synth/create_project.tcl), in HVIO banks 5A, 5B and 6A-6D at 1.8 V VCCIO. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../multi_adder/README.md#ports) for the pin functions.
