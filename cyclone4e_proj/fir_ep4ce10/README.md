# FIR — Cyclone IV E EP4CE10 build
Quartus Prime Lite build of [`fir`](../../fir/) for the smallest Cyclone IV E device in this study. The functional specification, RTL, testbench and simulation are in [`fir/`](../../fir/); this directory holds only the build settings.

## Target device and parameters
EP4CE10U14I7 with `DATA_TYPE` = INT, `MULT_WIDTH` = 8, `NUM_TAPS` = 6, `NUM_FILTERS` = 10, `NUM_CHANNELS` = 12, `NUM_COEF_REG_FILTERS` = 9, `RAM_STYLE` = M9K, `NUM_LOGIC_RAM_FILTERS` = 4, `LOGIC_RAM_STYLE` = logic, `NUM_LOGIC_MULT_FILTERS` = 4, `LOGIC_MUL_LATENCY` = 3 (set in `synth/build.tcl`). The requested EP4CE10U14C6N is not in Quartus Prime Lite 25.1std; EP4CE10U14I7 is the fastest grade available for the same die and package.

The build is sized to about 80% of the device's multipliers, block RAM and logic (see [Sizing a build](../../fir/README.md#sizing-a-build)):

| Resource | Used |
| --- | --- |
| LEs | 8,142 / 10,320 ( 79 % ) |
| 9-bit embedded multipliers | 36 / 46 ( 78 % ) |
| M9Ks | 36 / 46 ( 78 % ) |
| Pins | 39 / 180 ( 22 % ) |

Filters 0-3 build their multipliers and delay lines from logic (`NUM_LOGIC_MULT_FILTERS` = `NUM_LOGIC_RAM_FILTERS` = 4) to fill the LEs. Filters 4-9 use the embedded multipliers and M9K delay lines; filters 0-8 keep their coefficients in registers (`NUM_COEF_REG_FILTERS` = 9) and filter 9 keeps one per channel in M9Ks, which brings the M9K count to 36 (5 delay lines × 6 filters + 6 coefficient RAMs). The logic multipliers have three pipeline stages (`LOGIC_MUL_LATENCY` = 3) so that they do not set Fmax.

Each clock the 10 filters of 6 taps do 60 multiplies and 50 adds: 110 operations, or 25 GOPS at Fmax.

## Build
From the repository root run `synth/build.sh cyclone4e_proj/fir_ep4ce10`. It needs `QUARTUS_ROOTDIR`; see [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`fir.sdc`](../../synth/fir.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `fir_ep4ce10` in `synth/gen/`, compiles it with the clock at 215 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/fir_ep4ce10.fmax.pow.summary`: 468.53 mW), at the device's practical Fmax (`synth/gen/output_files/fir_ep4ce10.practical.pow.summary`; see [results](../../docs/results.md)), at 50 MHz and 100 MHz (`synth/gen/output_files/fir_ep4ce10.f50.pow.summary`, `.f100.pow.summary`) and at the fit clock (report `synth/gen/output_files/fir_ep4ce10.pow.summary`: 447.46 mW). Toggle rates are vectorless: `data_i` toggles on 50% of the clocks, to match random samples, and the static coefficient and reset inputs not at all ([`fir_power.tcl`](../../synth/fir_power.tcl)). The programming file is `synth/gen/output_files/fir_ep4ce10.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The data, coefficient and reset inputs and `data_o` are false paths in [`fir.sdc`](../../synth/fir.sdc): they only feed and observe the filters in this benchmark, so Fmax is set by the register-to-register paths: 227.38 MHz at the slowest corner, for 18.7 pJ per operation.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 400 MHz, with 16 channels, reached 241.1 MHz. With 12 channels (to bring the LEs down to about 80%) a fit at 230 MHz reached 222.6 MHz, short of its target, so `fit_clock_mhz` is 215 MHz. The build meets it with no negative slack.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../fir/README.md#ports) for the pin functions.
