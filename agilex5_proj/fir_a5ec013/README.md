# FIR — Agilex 5 A5EC013 build
Quartus Prime Pro build of [`fir`](../../fir/) for the larger Agilex 5 E-Series group B device in this study. The functional specification, RTL, testbench and simulation are in [`fir/`](../../fir/); this directory holds only the build settings.

## Target device and parameters
A5EC013BM16AE4S with `DATA_TYPE` = INT, `MULT_WIDTH` = 8, `NUM_TAPS` = 8, `NUM_FILTERS` = 84, `NUM_CHANNELS` = 16, `NUM_COEF_REG_FILTERS` = 84, `RAM_STYLE` = M20K, `NUM_LOGIC_RAM_FILTERS` = 44, `LOGIC_RAM_STYLE` = logic, `NUM_LOGIC_MULT_FILTERS` = 9, `LOGIC_MUL_LATENCY` = 3, `COEF_LOAD_CLOCKS` = 2 (set in `synth/build.tcl`). The requested A5EA013BM16AE4S does not exist (see [`agilex5_proj/AGENTS.md`](../AGENTS.md)); the A5EC013BM16AE4S is the same die, package and speed grade with transceivers and cryptographic services, which are not used.

The build is sized to about 80% of the device's DSP blocks, block RAM and logic (see [Sizing a build](../../fir/README.md#sizing-a-build)), scaled from [`fir_a3cw135`](../../agilex3_proj/fir_a3cw135/) to this device's slightly larger counts:

| Resource | Used |
| --- | --- |
| ALMs | 38,273 / 46,800 ( 82 % ) |
| DSP blocks | 150 / 188 ( 80 % ) |
| M20Ks | 280 / 358 ( 78 % ) |
| Pins | 32 / 254 ( 13 % ) |

Quartus puts four INT8 multipliers in each Agilex 5 DSP block, so 80% of the DSP blocks needs 75 filters, more than 80% of the M20Ks can serve. Filters 0-8 build their multipliers and delay lines from logic to fill the ALMs. Filters 9-43 use DSP blocks with logic delay lines (`NUM_LOGIC_RAM_FILTERS` = 44), and filters 44-83 DSP blocks with M20K delay lines (40 × 7 = 280 M20Ks). Every filter keeps its coefficients in registers. The logic multipliers have three pipeline stages (`LOGIC_MUL_LATENCY` = 3) so that they do not set Fmax.

Each clock the 84 filters of 8 taps do 672 multiplies and 588 adds: 1260 operations, or 653 GOPS at Fmax.

## Build
From the repository root run `source setup_env_pro.sh`, then `synth/build.sh agilex5_proj/fir_a5ec013`. Agilex 5 needs Quartus Prime Pro, so `QUARTUS_ROOTDIR` must point at the Pro install. See [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`fir.sdc`](../../synth/fir.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `fir_a5ec013` in `synth/gen/`, compiles it with the clock at 500 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/fir_a5ec013.fmax.pow.summary`: 2.955 W), at the practical Fmax of 358 MHz (`.practical.pow.summary`: 2.329 W), at 50 and 100 MHz (`.f50`, `.f100`: 1.126 W, 1.321 W) and at the fit clock (`.pow.summary`: 2.884 W). Toggle rates: `data_i` toggles on 50% of the clocks, to match random samples, and the static coefficient and reset inputs not at all ([`fir_power.tcl`](../../synth/fir_power.tcl)). Quartus Prime Pro 26.3 has no vectorless estimation for Agilex 5 ("Use vectorless estimation" is Off in the power report), so the input rates do not propagate into the design: every internal node takes the default toggle rate of 12.5%. On the Lite FIR builds, vectorless estimation gives an average of about 10% of the clock, so the default is close for this design. The programming file is `synth/gen/output_files/fir_a5ec013.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The data, coefficient and reset inputs and `data_o` are false paths in [`fir.sdc`](../../synth/fir.sdc): they only feed and observe the filters in this benchmark, so Fmax is set by the register-to-register paths. The build reports 518.4 MHz at the slowest corner, restricted and unrestricted, for 4.5 pJ per operation.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 800 MHz reached 514.4 MHz restricted (555.86 MHz unrestricted), capped by a minimum period restriction of the core (406,926 failing endpoints), so `fit_clock_mhz` is set to 500 MHz, which the build meets with no negative slack. The cap is in the core, not the `sys_clk` pin, so a true differential clock would not raise it; `sys_clk` stays a 1.8-V LVCMOS pin.

## Pins
All pins use the 1.8-V LVCMOS I/O standard, set for Agilex 5 by [`create_project.tcl`](../../synth/create_project.tcl), in HVIO banks 5A and 5B at 1.8 V VCCIO. The package has only 40 HVIO pins, so coefficients are loaded over two clocks (`COEF_LOAD_CLOCKS` = 2), which brings the pin count from 42 to 32. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../fir/README.md#ports) for the pin functions.
