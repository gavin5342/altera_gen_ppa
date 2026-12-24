# FIR — Agilex 5 A5EC065 build
Quartus Prime Pro build of [`fir`](../../fir/) for the Agilex 5 E-Series group A device in this study, the largest die at the fastest speed grade. The functional specification, RTL, testbench and simulation are in [`fir/`](../../fir/); this directory holds only the build settings.

## Target device and parameters
A5EC065AB23AE1V with `DATA_TYPE` = INT, `MULT_WIDTH` = 8, `NUM_TAPS` = 8, `NUM_FILTERS` = 392, `NUM_CHANNELS` = 16, `NUM_COEF_REG_FILTERS` = 392, `RAM_STYLE` = M20K, `NUM_LOGIC_RAM_FILTERS` = 208, `LOGIC_RAM_STYLE` = logic, `NUM_LOGIC_MULT_FILTERS` = 54, `LOGIC_MUL_LATENCY` = 3 (set in `synth/build.tcl`). The requested A5EA013AM16AE1S does not exist (see [`agilex5_proj/AGENTS.md`](../AGENTS.md)); speed grade 1 is offered only on the larger group A dies, as SmartVID parts.

The build is sized to about 80% of the device's DSP blocks, block RAM and logic (see [Sizing a build](../../fir/README.md#sizing-a-build)):

| Resource | Used |
| --- | --- |
| ALMs | 178,110 / 222,400 ( 80 % ) |
| DSP blocks | 676 / 846 ( 80 % ) |
| M20Ks | 1,288 / 1,611 ( 80 % ) |
| Pins | 44 / 280 ( 16 % ) |

Quartus puts four INT8 multipliers in each Agilex 5 DSP block, group A as well as group B, so 80% of the DSP blocks needs 338 filters, more than 80% of the M20Ks can serve. Filters 0-53 build their multipliers and delay lines from logic to fill the ALMs. Filters 54-207 use DSP blocks with logic delay lines (`NUM_LOGIC_RAM_FILTERS` = 208), and filters 208-391 DSP blocks with M20K delay lines (184 × 7 = 1,288 M20Ks). Every filter keeps its coefficients in registers. The logic multipliers have three pipeline stages (`LOGIC_MUL_LATENCY` = 3) so that they do not set Fmax. The sizing was calculated from the per-filter ALM counts of the Agilex 3 builds, and the first trial fit landed at 80% of each resource.

Each clock the 392 filters of 8 taps do 3,136 multiplies and 2,744 adds: 5,880 operations, or 3,289 GOPS at Fmax.

## Build
From the repository root run `source setup_env_pro.sh`, then `synth/build.sh agilex5_proj/fir_a5ec065`. Agilex 5 needs Quartus Prime Pro, so `QUARTUS_ROOTDIR` must point at the Pro install. See [Tool setup](../../README.md#tool-setup) in the root README. A compile takes about 45 minutes.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`fir.sdc`](../../synth/fir.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `fir_a5ec065` in `synth/gen/`, compiles it with the clock at 540 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/fir_a5ec065.fmax.pow.summary`: 14.706 W), at the practical Fmax of 358 MHz (`.practical.pow.summary`: 10.132 W), at 50 and 100 MHz (`.f50`, `.f100`: 3.461 W, 4.542 W) and at the fit clock (`.pow.summary`: 14.273 W). These include the SmartVID savings the Power Analyzer reports for this `V` part (0.29-0.60 W). Toggle rates: `data_i` toggles on 50% of the clocks, to match random samples, and the static coefficient and reset inputs not at all ([`fir_power.tcl`](../../synth/fir_power.tcl)). Quartus Prime Pro 26.3 has no vectorless estimation for Agilex 5 ("Use vectorless estimation" is Off in the power report), so the input rates do not propagate into the design: every internal node takes the default toggle rate of 12.5%. On the Lite FIR builds, vectorless estimation gives an average of about 10% of the clock, so the default is close for this design. The programming file is `synth/gen/output_files/fir_a5ec065.sof`; the Assembler does not write it until the pin locations and the SmartVID power management settings (PMBus) are assigned.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The data, coefficient and reset inputs and `data_o` are false paths in [`fir.sdc`](../../synth/fir.sdc): they only feed and observe the filters in this benchmark, so Fmax is set by the register-to-register paths. The build reports 559.28 MHz at the slowest corner, for 4.5 pJ per operation. That is a device limit, a minimum pulse width restriction of the core; the filter paths themselves reach 577.7 MHz unrestricted.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 800 MHz reached 559.28 MHz restricted (648.93 MHz unrestricted), capped by a minimum period restriction of the core (982,673 failing endpoints), so `fit_clock_mhz` is set to 540 MHz, which the build meets with no negative slack. The cap is in the core, not the `sys_clk` pin, so a true differential clock would not raise it; `sys_clk` stays a 1.8-V LVCMOS pin.

## Pins
All pins use the 1.8-V LVCMOS I/O standard, set for Agilex 5 by [`create_project.tcl`](../../synth/create_project.tcl), in HVIO banks 5A, 6A, 6B, 6C and 6D at 1.8 V VCCIO. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../fir/README.md#ports) for the pin functions.
