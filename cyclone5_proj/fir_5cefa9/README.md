# FIR — Cyclone V 5CEFA9 build
Quartus Prime Lite build of [`fir`](../../fir/) for the largest Cyclone V device in this study. The functional specification, RTL, testbench and simulation are in [`fir/`](../../fir/); this directory holds only the build settings.

## Target device and parameters
5CEFA9U19C7 with `DATA_TYPE` = INT, `MULT_WIDTH` = 8, `NUM_TAPS` = 8, `NUM_FILTERS` = 178, `NUM_CHANNELS` = 16, `NUM_COEF_REG_FILTERS` = 116, `RAM_STYLE` = M10K, `NUM_LOGIC_RAM_FILTERS` = 110, `LOGIC_RAM_STYLE` = logic, `NUM_LOGIC_MULT_FILTERS` = 110, `LOGIC_MUL_LATENCY` = 3 (set in `synth/build.tcl`).

The build is sized to about 80% of the device's multipliers, block RAM and logic (see [Sizing a build](../../fir/README.md#sizing-a-build)):

| Resource | Used |
| --- | --- |
| ALMs | 93,247 / 113,560 ( 82 % ) |
| DSP blocks | 272 / 342 ( 80 % ) |
| M10Ks | 972 / 1,220 |
| Pins | 43 / 240 ( 18 % ) |

Filters 0-109 build their multipliers and delay lines from logic to fill the ALMs. Filters 110-177 use DSP blocks and M10K delay lines; filters 110-115 keep register coefficients (`NUM_COEF_REG_FILTERS` = 116) and filters 116-177 one per channel in M10Ks: 6 × 7 + 62 × 15 = 972 M10Ks. Quartus puts two INT8 multipliers and an adder in each DSP block, so 544 multipliers take 272 blocks. The logic multipliers have three pipeline stages (`LOGIC_MUL_LATENCY` = 3) so that they do not set Fmax.

Each clock the 178 filters of 8 taps do 1424 multiplies and 1246 adds: 2670 operations, or 580 GOPS at Fmax.

## Build
From the repository root run `synth/build.sh cyclone5_proj/fir_5cefa9`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`fir.sdc`](../../synth/fir.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `fir_5cefa9` in `synth/gen/`, compiles it with the clock at 214 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/fir_5cefa9.fmax.pow.summary`: 6354.36 mW), at the device's practical Fmax (`synth/gen/output_files/fir_5cefa9.practical.pow.summary`; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`synth/gen/output_files/fir_5cefa9.f50.pow.summary`, `.f100.pow.summary`) and at the fit clock (report `synth/gen/output_files/fir_5cefa9.pow.summary`: 6269.13 mW). Toggle rates are vectorless: `data_i` toggles on 50% of the clocks, to match random samples, and the static coefficient and reset inputs not at all ([`fir_power.tcl`](../../synth/fir_power.tcl)). The programming file is `synth/gen/output_files/fir_5cefa9.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The data, coefficient and reset inputs and `data_o` are false paths in [`fir.sdc`](../../synth/fir.sdc): they only feed and observe the filters in this benchmark, so Fmax is set by the register-to-register paths: 217.34 MHz at the slowest corner, for 11 pJ per operation.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 400 MHz reached 225.7 MHz, so `fit_clock_mhz` is 214 MHz. The build meets it with no negative slack.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../fir/README.md#ports) for the pin functions.
