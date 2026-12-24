# FIR — Cyclone V 5CEFA4 build
Quartus Prime Lite build of [`fir`](../../fir/) for the smallest Cyclone V device in this study. The functional specification, RTL, testbench and simulation are in [`fir/`](../../fir/); this directory holds only the build settings.

## Target device and parameters
5CEFA4M13C6 with `DATA_TYPE` = INT, `MULT_WIDTH` = 8, `NUM_TAPS` = 8, `NUM_FILTERS` = 32, `NUM_CHANNELS` = 16, `NUM_COEF_REG_FILTERS` = 16, `RAM_STYLE` = M10K, `NUM_LOGIC_RAM_FILTERS` = 16, `LOGIC_RAM_STYLE` = logic, `NUM_LOGIC_MULT_FILTERS` = 19, `LOGIC_MUL_LATENCY` = 3 (set in `synth/build.tcl`).

The build is sized to about 80% of the device's multipliers, block RAM and logic (see [Sizing a build](../../fir/README.md#sizing-a-build)):

| Resource | Used |
| --- | --- |
| ALMs | 15,084 / 18,480 ( 82 % ) |
| DSP blocks | 52 / 66 ( 79 % ) |
| M10Ks | 240 / 308 |
| Pins | 40 / 223 ( 18 % ) |

Filters 0-15 build their multipliers and delay lines from logic, with register coefficients, to fill the ALMs. Filters 16-18 have logic multipliers but M10K delay lines and coefficients (`NUM_LOGIC_MULT_FILTERS` = 19, `NUM_LOGIC_RAM_FILTERS` = `NUM_COEF_REG_FILTERS` = 16), adding M10Ks without DSP blocks. Filters 19-31 use DSP blocks with M10K delay lines and coefficients: 16 × 15 = 240 M10Ks. Quartus puts two INT8 multipliers and the first adder of each filter's tree in one DSP block (sum-of-two mode), so 104 multipliers take 52 blocks. The logic multipliers have three pipeline stages (`LOGIC_MUL_LATENCY` = 3) so that they do not set Fmax.

Each clock the 32 filters of 8 taps do 256 multiplies and 224 adds: 480 operations, or 134 GOPS at Fmax.

## Build
From the repository root run `synth/build.sh cyclone5_proj/fir_5cefa4`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`fir.sdc`](../../synth/fir.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `fir_5cefa4` in `synth/gen/`, compiles it with the clock at 262 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/fir_5cefa4.fmax.pow.summary`: 1678.31 mW), at the device's practical Fmax (`synth/gen/output_files/fir_5cefa4.practical.pow.summary`; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`synth/gen/output_files/fir_5cefa4.f50.pow.summary`, `.f100.pow.summary`) and at the fit clock (report `synth/gen/output_files/fir_5cefa4.pow.summary`: 1590.99 mW). Toggle rates are vectorless: `data_i` toggles on 50% of the clocks, to match random samples, and the static coefficient and reset inputs not at all ([`fir_power.tcl`](../../synth/fir_power.tcl)). The programming file is `synth/gen/output_files/fir_5cefa4.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The data, coefficient and reset inputs and `data_o` are false paths in [`fir.sdc`](../../synth/fir.sdc): they only feed and observe the filters in this benchmark, so Fmax is set by the register-to-register paths: 278.94 MHz at the slowest corner, for 12.5 pJ per operation.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 400 MHz reached 276.9 MHz, so `fit_clock_mhz` is 262 MHz. The build meets it with no negative slack.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../fir/README.md#ports) for the pin functions.
