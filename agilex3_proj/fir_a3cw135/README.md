# FIR — Agilex 3 A3CW135 build
Quartus Prime Pro build of [`fir`](../../fir/) for the largest Agilex 3 device in this study. The functional specification, RTL, testbench and simulation are in [`fir/`](../../fir/); this directory holds only the build settings.

## Target device and parameters
A3CW135BM16AE6S with `DATA_TYPE` = INT, `MULT_WIDTH` = 8, `NUM_TAPS` = 8, `NUM_FILTERS` = 82, `NUM_CHANNELS` = 16, `NUM_COEF_REG_FILTERS` = 82, `RAM_STYLE` = M20K, `NUM_LOGIC_RAM_FILTERS` = 42, `LOGIC_RAM_STYLE` = logic, `NUM_LOGIC_MULT_FILTERS` = 9, `LOGIC_MUL_LATENCY` = 3, `COEF_LOAD_CLOCKS` = 2 (set in `synth/build.tcl`).

The build is sized to about 80% of the device's DSP blocks, block RAM and logic (see [Sizing a build](../../fir/README.md#sizing-a-build)):

| Resource | Used |
| --- | --- |
| ALMs | 35,623 / 45,800 ( 78 % ) |
| DSP blocks | 146 / 184 ( 79 % ) |
| M20Ks | 280 / 353 ( 79 % ) |
| Pins | 32 / 254 ( 13 % ) |

Quartus puts four INT8 multipliers in each Agilex 3 DSP block, so 80% of the DSP blocks needs 73 filters, more than 80% of the M20Ks can serve. Filters 0-8 build their multipliers and delay lines from logic to fill the ALMs. Filters 9-41 use DSP blocks with logic delay lines (`NUM_LOGIC_RAM_FILTERS` = 42), and filters 42-81 DSP blocks with M20K delay lines (40 × 7 = 280 M20Ks). Every filter keeps its coefficients in registers. The logic multipliers have three pipeline stages (`LOGIC_MUL_LATENCY` = 3) so that they do not set Fmax. A logic filter takes about 1,090 ALMs, a DSP filter with logic delay lines about 700 and one with M20K delay lines about 80; a first trial with 41 logic filters needed 109% of the ALMs, and one with 13 used 90%.

Each clock the 82 filters of 8 taps do 656 multiplies and 574 adds: 1230 operations, or 510 GOPS at Fmax.

## Build
From the repository root run `source setup_env_pro.sh`, then `synth/build.sh agilex3_proj/fir_a3cw135`. Agilex 3 needs Quartus Prime Pro, so `QUARTUS_ROOTDIR` must point at the Pro install. See [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`fir.sdc`](../../synth/fir.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `fir_a3cw135` in `synth/gen/`, compiles it with the clock at 400 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/fir_a3cw135.fmax.pow.summary`: 2.378 W), at the practical Fmax of 286.4 MHz (`.practical.pow.summary`: 1.934 W), at 50 and 100 MHz (`.f50`, `.f100`: 1.116 W, 1.289 W) and at the fit clock (`.pow.summary`: 2.326 W). Toggle rates: `data_i` toggles on 50% of the clocks, to match random samples, and the static coefficient and reset inputs not at all ([`fir_power.tcl`](../../synth/fir_power.tcl)). Quartus Prime Pro 26.3 has no vectorless estimation for Agilex 3 ("Use vectorless estimation" is Off in the power report), so the input rates do not propagate into the design: every internal node takes the default toggle rate of 12.5%. On the Lite FIR builds, vectorless estimation gives an average of about 10% of the clock, so the default is close for this design. The programming file is `synth/gen/output_files/fir_a3cw135.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The data, coefficient and reset inputs and `data_o` are false paths in [`fir.sdc`](../../synth/fir.sdc): they only feed and observe the filters in this benchmark, so Fmax is set by the register-to-register paths. The build reports 414.94 MHz at the slowest corner, for 4.7 pJ per operation. That is a device limit: the minimum period of every core register at this speed grade is 2.41 ns. The filter paths themselves reach 467.29 MHz unrestricted.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 600 MHz, with 13 logic filters, reached 414.94 MHz restricted (515.73 MHz unrestricted), so `fit_clock_mhz` is set to 400 MHz, which the build meets with no negative slack. The restriction comes from the core registers, not the `sys_clk` pin, so a true differential clock would not raise it; `sys_clk` stays a 1.8-V LVCMOS pin.

## Pins
All pins use the 1.8-V LVCMOS I/O standard, set for Agilex 3 by [`create_project.tcl`](../../synth/create_project.tcl), in HVIO banks 5A and 5B at 1.8 V VCCIO. The package has only 40 HVIO pins, so coefficients are loaded over two clocks (`COEF_LOAD_CLOCKS` = 2), which brings the pin count from 42 to 32. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../fir/README.md#ports) for the pin functions.
