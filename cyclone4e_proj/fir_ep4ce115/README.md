# FIR — Cyclone IV E EP4CE115 build
Quartus Prime Lite build of [`fir`](../../fir/) for the largest Cyclone IV E device in this study. The functional specification, RTL, testbench and simulation are in [`fir/`](../../fir/); this directory holds only the build settings.

## Target device and parameters
EP4CE115F23C7 with `DATA_TYPE` = INT, `MULT_WIDTH` = 8, `NUM_TAPS` = 8, `NUM_FILTERS` = 82, `NUM_CHANNELS` = 16, `NUM_COEF_REG_FILTERS` = 82, `RAM_STYLE` = M9K, `NUM_LOGIC_RAM_FILTERS` = 33, `LOGIC_RAM_STYLE` = logic, `NUM_LOGIC_MULT_FILTERS` = 29, `LOGIC_MUL_LATENCY` = 3 (set in `synth/build.tcl`). The requested EP4CE115F23C6N is not in Quartus Prime Lite 25.1std; EP4CE115F23C7 is the fastest grade available for the same die and package.

The build is sized to about 80% of the device's multipliers, block RAM and logic (see [Sizing a build](../../fir/README.md#sizing-a-build)):

| Resource | Used |
| --- | --- |
| LEs | 93,461 / 114,480 ( 82 % ) |
| 9-bit embedded multipliers | 424 / 532 ( 80 % ) |
| M9Ks | 343 / 432 ( 79 % ) |
| Pins | 42 / 281 ( 15 % ) |

Filters 0-28 build their multipliers and delay lines from logic to fill the LEs. Filters 29-32 use embedded multipliers with logic delay lines (`NUM_LOGIC_RAM_FILTERS` = 33), and filters 33-81 embedded multipliers with M9K delay lines (49 × 7 = 343 M9Ks). Every filter keeps its coefficients in registers (`NUM_COEF_REG_FILTERS` = 82): M9K coefficients would need more blocks than 80% allows. The logic multipliers have three pipeline stages (`LOGIC_MUL_LATENCY` = 3) so that they do not set Fmax.

Each clock the 82 filters of 8 taps do 656 multiplies and 574 adds: 1230 operations, or 253 GOPS at Fmax.

## Build
From the repository root run `synth/build.sh cyclone4e_proj/fir_ep4ce115`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`fir.sdc`](../../synth/fir.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `fir_ep4ce115` in `synth/gen/`, compiles it with the clock at 188 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/fir_ep4ce115.fmax.pow.summary`: 3945.83 mW), at the device's practical Fmax (`synth/gen/output_files/fir_ep4ce115.practical.pow.summary`; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`synth/gen/output_files/fir_ep4ce115.f50.pow.summary`, `.f100.pow.summary`) and at the fit clock (report `synth/gen/output_files/fir_ep4ce115.pow.summary`: 3620.2 mW). Toggle rates are vectorless: `data_i` toggles on 50% of the clocks, to match random samples, and the static coefficient and reset inputs not at all ([`fir_power.tcl`](../../synth/fir_power.tcl)). The programming file is `synth/gen/output_files/fir_ep4ce115.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The data, coefficient and reset inputs and `data_o` are false paths in [`fir.sdc`](../../synth/fir.sdc): they only feed and observe the filters in this benchmark, so Fmax is set by the register-to-register paths: 205.89 MHz at the slowest corner, for 15.6 pJ per operation.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 400 MHz, with 33 logic filters, reached 198.4 MHz, so `fit_clock_mhz` is 188 MHz. The build meets it with no negative slack.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../fir/README.md#ports) for the pin functions.
