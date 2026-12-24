# FIR — MAX 10 10M50 build
Quartus Prime Lite build of [`fir`](../../fir/) for the largest MAX 10 device in this study. The functional specification, RTL, testbench and simulation are in [`fir/`](../../fir/); this directory holds only the build settings.

## Target device and parameters
10M50DAF256I6G with `DATA_TYPE` = INT, `MULT_WIDTH` = 8, `NUM_TAPS` = 8, `NUM_FILTERS` = 38, `NUM_CHANNELS` = 16, `NUM_COEF_REG_FILTERS` = 38, `RAM_STYLE` = M9K, `NUM_LOGIC_RAM_FILTERS` = 17, `LOGIC_RAM_STYLE` = logic, `NUM_LOGIC_MULT_FILTERS` = 9, `LOGIC_MUL_LATENCY` = 3 (set in `synth/build.tcl`).

The build is sized to about 80% of the device's multipliers, block RAM and logic (see [Sizing a build](../../fir/README.md#sizing-a-build)):

| Resource | Used |
| --- | --- |
| LEs | 40,443 / 49,760 ( 81 % ) |
| 9-bit embedded multipliers | 232 / 288 ( 81 % ) |
| M9Ks | 147 / 182 ( 81 % ) |
| Pins | 41 / 178 ( 23 % ) |

Filters 0-8 build their multipliers and delay lines from logic to fill the LEs. Filters 9-16 use embedded multipliers with logic delay lines (`NUM_LOGIC_RAM_FILTERS` = 17), and filters 17-37 embedded multipliers with M9K delay lines (21 × 7 = 147 M9Ks). Every filter keeps its coefficients in registers. The logic multipliers have three pipeline stages (`LOGIC_MUL_LATENCY` = 3) so that they do not set Fmax.

Each clock the 38 filters of 8 taps do 304 multiplies and 266 adds: 570 operations, or 133 GOPS at Fmax.

## Build
From the repository root run `synth/build.sh max10_proj/fir_10m50`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`fir.sdc`](../../synth/fir.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `fir_10m50` in `synth/gen/`, compiles it with the clock at 212 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/fir_10m50.fmax.pow.summary`: 2103.75 mW), at the device's practical Fmax (`synth/gen/output_files/fir_10m50.practical.pow.summary`; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`synth/gen/output_files/fir_10m50.f50.pow.summary`, `.f100.pow.summary`) and at the fit clock (report `synth/gen/output_files/fir_10m50.pow.summary`: 1926.25 mW). Toggle rates are vectorless: `data_i` toggles on 50% of the clocks, to match random samples, and the static coefficient and reset inputs not at all ([`fir_power.tcl`](../../synth/fir_power.tcl)). The programming file is `synth/gen/output_files/fir_10m50.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The data, coefficient and reset inputs and `data_o` are false paths in [`fir.sdc`](../../synth/fir.sdc): they only feed and observe the filters in this benchmark, so Fmax is set by the register-to-register paths: 233.97 MHz at the slowest corner, for 15.8 pJ per operation.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 400 MHz, with 10 logic filters, reached 223.5 MHz, so `fit_clock_mhz` is 212 MHz. The build meets it with no negative slack.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../fir/README.md#ports) for the pin functions.
