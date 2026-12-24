# FIR — MAX 10 10M02 build
Quartus Prime Lite build of [`fir`](../../fir/) for the smallest MAX 10 device in this study. The functional specification, RTL, testbench and simulation are in [`fir/`](../../fir/); this directory holds only the build settings.

## Target device and parameters
10M02DCV36C7G with `DATA_TYPE` = INT, `MULT_WIDTH` = 8, `NUM_TAPS` = 6, `NUM_FILTERS` = 4, `NUM_CHANNELS` = 9, `NUM_COEF_REG_FILTERS` = 4, `RAM_STYLE` = M9K, `NUM_LOGIC_RAM_FILTERS` = 2, `LOGIC_RAM_STYLE` = logic, `NUM_LOGIC_MULT_FILTERS` = 0, `COEF_LOAD_CLOCKS` = 8, `OUT_WIDTH` = 2 (set in `synth/build.tcl`).

The build is sized to about 80% of the device's multipliers, block RAM and logic (see [Sizing a build](../../fir/README.md#sizing-a-build)):

| Resource | Used |
| --- | --- |
| LEs | 1,750 / 2,304 ( 76 % ) |
| 9-bit embedded multipliers | 24 / 32 ( 75 % ) |
| M9Ks | 10 / 12 ( 83 % ) |
| Pins | 19 / 27 ( 70 % ) |

Four filters of 6 taps use 24 of the 32 9-bit embedded multipliers; more would leave no room in the M9Ks or LEs. Filters 2 and 3 have M9K delay lines (2 × 5 = 10 of 12 M9Ks); filters 0 and 1 have logic delay lines, which with 9 channels bring the LEs to 76%. All coefficients are in registers. The 36-ball package has too few pins for full-width ports, so coefficients are loaded 1 bit per port per clock (`COEF_LOAD_CLOCKS` = 8) and `data_o` is folded to 2 bits (`OUT_WIDTH` = 2): 18 signals on 19 pins, counting both pins of the LVDS clock.

Each clock the 4 filters of 6 taps do 24 multiplies and 20 adds: 44 operations, or 11.2 GOPS at Fmax.

## Build
From the repository root run `synth/build.sh max10_proj/fir_10m02`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`fir.sdc`](../../synth/fir.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `fir_10m02` in `synth/gen/`, compiles it with the clock at 240 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/fir_10m02.fmax.pow.summary`: 195.81 mW), at the device's practical Fmax (`synth/gen/output_files/fir_10m02.practical.pow.summary`; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`synth/gen/output_files/fir_10m02.f50.pow.summary`, `.f100.pow.summary`) and at the fit clock (report `synth/gen/output_files/fir_10m02.pow.summary`: 187.63 mW). Toggle rates are vectorless: `data_i` toggles on 50% of the clocks, to match random samples, and the static coefficient and reset inputs not at all ([`fir_power.tcl`](../../synth/fir_power.tcl)). The programming file is `synth/gen/output_files/fir_10m02.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The data, coefficient and reset inputs and `data_o` are false paths in [`fir.sdc`](../../synth/fir.sdc): they only feed and observe the filters in this benchmark, so Fmax is set by the register-to-register paths: 255.62 MHz at the slowest corner, for 17.4 pJ per operation.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 400 MHz reached 254.8 MHz with an LVDS clock, so `fit_clock_mhz` is 240 MHz. The build meets it with no negative slack. With a 3.3-V LVCMOS `sys_clk` pin, Fmax was restricted to that pin's 250 MHz toggle rate, so `sys_clk` is an LVDS input (set in `synth/build.tcl`).

## Pins
All pins use the 3.3-V LVCMOS I/O standard, except `sys_clk`, which is an LVDS pair (`sys_clk` and `sys_clk(n)`) in a 2.5-V VCCIO bank. In the 36-ball package banks 1A, 1B, 2 and 8 share one VCCIO supply, so the LVDS clock sets them all to 2.5 V; the Fitter accepts the 3.3-V LVCMOS inputs placed there and puts both outputs in 3.3-V bank 3. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../fir/README.md#ports) for the pin functions.
