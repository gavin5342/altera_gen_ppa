# FIR — Cyclone 10 GX 10CX220 build
Quartus Prime Pro build of [`fir`](../../fir/) for the Cyclone 10 GX device in this study. The functional specification, RTL, testbench and simulation are in [`fir/`](../../fir/); this directory holds only the build settings.

## Target device and parameters
10CX220YU484E6G with `DATA_TYPE` = INT, `MULT_WIDTH` = 8, `NUM_TAPS` = 8, `NUM_FILTERS` = 114, `NUM_CHANNELS` = 16, `NUM_COEF_REG_FILTERS` = 89, `RAM_STYLE` = M20K, `NUM_LOGIC_RAM_FILTERS` = 76, `LOGIC_RAM_STYLE` = logic, `NUM_LOGIC_MULT_FILTERS` = 76, `LOGIC_MUL_LATENCY` = 3 (set in `synth/build.tcl`).

The build is sized to about 80% of the device's DSP blocks, block RAM and logic (see [Sizing a build](../../fir/README.md#sizing-a-build)):

| Resource | Used |
| --- | --- |
| ALMs | 64,311 / 80,330 ( 80 % ) |
| DSP blocks | 152 / 192 ( 79 % ) |
| M20Ks | 466 / 587 ( 79 % ) |
| Pins | 42 / 216 ( 19 % ) |

Filters 0-75 build their multipliers and delay lines from logic to fill the ALMs (about 805 ALMs each). Filters 76-113 use DSP blocks and M20K delay lines; filters 76-88 keep register coefficients (`NUM_COEF_REG_FILTERS` = 89) and filters 89-113 one per channel in M20Ks: 13 × 7 + 25 × 15 = 466 M20Ks. Quartus puts two INT8 multipliers in each DSP block, so 304 multipliers take 152 blocks. The logic multipliers have three pipeline stages (`LOGIC_MUL_LATENCY` = 3) so that they do not set Fmax.

Each clock the 114 filters of 8 taps do 912 multiplies and 798 adds: 1710 operations, or 473 GOPS at Fmax.

## Build
From the repository root run `source setup_env_pro.sh`, then `synth/build.sh cyclone10gx_proj/fir_10cx220`. Cyclone 10 GX needs Quartus Prime Pro, so `QUARTUS_ROOTDIR` must point at the Pro install. See [Tool setup](../../README.md#tool-setup) in the root README.

`synth/build.tcl` holds only this build's device and design parameters. The build flow, Quartus project settings, Power Analyzer conditions (typical device, Tj = 70 °C) and timing constraints ([`fir.sdc`](../../synth/fir.sdc)) are shared by all builds, in [`synth/`](../../synth/) at the repository root.

The flow creates the Quartus project `fir_10cx220` in `synth/gen/`, compiles it with the clock at 262 MHz (`fit_clock_mhz` in `synth/build.tcl`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. It then runs the Power Analyzer with the clock at the Timing Analyzer Fmax (report `synth/gen/output_files/fir_10cx220.fmax.pow.summary`: 4606.94 mW), at 50 and 100 MHz (`.f50`, `.f100`: 2257.17 mW, 2775.25 mW) and at the fit clock (`.pow.summary`: 4453.67 mW). The Fmax is below the practical Fmax of 285 MHz, so `.practical.pow.summary` is a copy of the Fmax report. Toggle rates are vectorless: `data_i` toggles on 50% of the clocks, to match random samples, and the static coefficient and reset inputs not at all ([`fir_power.tcl`](../../synth/fir_power.tcl)). The Power Analyzer warns that it ignores the `data_i` percentage because the pin has no clock domain (warning 215008), but the result is the same as with the equivalent absolute rate (50% of the clock in transitions per second) on each `data_i` pin, so the rate is applied. The programming file is `synth/gen/output_files/fir_10cx220.sof`.

Everything under `synth/gen/` is generated and not tracked. Back-annotated pin locations go in `synth/build.tcl`.

The data, coefficient and reset inputs and `data_o` are false paths in [`fir.sdc`](../../synth/fir.sdc): they only feed and observe the filters in this benchmark, so Fmax is set by the register-to-register paths: 276.85 MHz at the slowest corner, for 9.7 pJ per operation.

The build is fitted for speed rather than for 50 MHz, because the Fitter stops optimizing once its constraint is met. A trial compile over-constrained to 500 MHz reached 286.45 MHz, but a build at 278 MHz reached only 261.99 MHz, so this full device varies by several percent from fit to fit; its near-critical paths are spread over delay lines into the DSP blocks, adder trees and logic multipliers. A fit at 262 MHz reached 276.85 MHz and one at 270 MHz 277.24 MHz, so `fit_clock_mhz` is 262 MHz, which the build meets with no negative slack. The `sys_clk` pin does not restrict Fmax, so it stays a 1.8 V single-ended pin.

## Pins
All pins use the 1.8 V I/O standard, set for Cyclone 10 GX by [`create_project.tcl`](../../synth/create_project.tcl). The Fitter places them in banks 2J and 2A, both at 1.8 V VCCIO. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into `synth/build.tcl` later. See [Ports](../../fir/README.md#ports) for the pin functions.
