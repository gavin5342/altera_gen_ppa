# FIR
This project is a parameterizable cascade of multichannel FIR filters. Every multiplier, delay-line RAM and adder works on every clock, so a build sized to fill a device's DSP blocks, block RAM and logic measures the power of the device doing the maximum number of multiply-accumulates per clock. It is family-independent: the RTL, testbench and simulation live here, and each FPGA family has its own Quartus build (see [Builds](#builds)). Samples and coefficients are signed integers of `MULT_WIDTH` bits, or IEEE 754 single (FP32) or half (FP16) precision.

## Parameters

| Parameter | Default | Description |
| --- | --- | --- |
| `DATA_TYPE` | `"INT"` | `"INT"` (signed integer), `"FP32"` or `"FP16"` |
| `MULT_WIDTH` | 18 | Sample and coefficient width for `"INT"`; ignored for floating point (32 or 16 bits) |
| `NUM_TAPS` | 8 | Taps per filter, so multipliers per filter |
| `NUM_FILTERS` | 2 | Filters in the cascade |
| `NUM_CHANNELS` | 4 | Time-multiplexed channels per filter; sets the depth of every delay line and coefficient RAM |
| `NUM_COEF_REG_FILTERS` | 0 | The first `NUM_COEF_REG_FILTERS` filters keep one coefficient per tap in a register, shared by all channels; the others keep one per tap and channel in RAM |
| `RAM_STYLE` | `"AUTO"` | Memory for delay lines and coefficients: `"M9K"`, `"M10K"`, `"M20K"`, `"MLAB"`, `"logic"` or `"AUTO"` |
| `NUM_LOGIC_RAM_FILTERS` | 0 | The first `NUM_LOGIC_RAM_FILTERS` filters use `LOGIC_RAM_STYLE` instead of `RAM_STYLE` |
| `LOGIC_RAM_STYLE` | `"logic"` | Memory style of those filters, normally `"logic"` (registers) or `"MLAB"` |
| `NUM_LOGIC_MULT_FILTERS` | 0 | The first `NUM_LOGIC_MULT_FILTERS` filters build their multipliers from logic; the others use DSP blocks |
| `MUL_LATENCY` | 2 (`"INT"`), 3 (FP) | Multiplier pipeline stages; raise it for Fmax. Minimum 1 for `"INT"`, 3 for FP |
| `ADD_LATENCY` | 1 (`"INT"`), 3 (FP) | Pipeline stages per adder-tree adder. Minimum 1 for `"INT"`, 3 for FP |

`WIDTH`, `FILTER_AW`, `TAP_AW` and `CHAN_AW` also appear in the parameter list but are derived. Leave them at their defaults: Quartus Lite does not accept `localparam` there.

## Clock and reset
 - `sys_clk` is a 50 MHz free-running oscillator.
 - `sys_rst` is an active-high asynchronous reset, assumed synchronized to `sys_clk` at the board level. It resets only the channel counter, the delay-line pointers and the coefficient write enables; the datapath has no reset.

## Operation
 - Every clock, `data_i` carries one sample. Samples are channel-interleaved: the k-th rising edge after `sys_rst` falls (k = 1, 2, ...) captures a sample of channel k mod `NUM_CHANNELS`, so a channel gets a new sample every `NUM_CHANNELS` clocks.
 - Filter f computes, per channel, y(n) = sum over k = 0 .. `NUM_TAPS`-1 of c<sub>f</sub>[k][channel] × x(n-k), where x(n-k) is that channel's sample k samples earlier (k × `NUM_CHANNELS` clocks).
 - **Cascade.** Filter 0 filters `data_i`. Filter f > 0 filters `data_i` XOR the output of filter f-1. For floating point only the fraction bits are XORed, so its input keeps the exponent of `data_i`. Every filter therefore feeds the last one, whose output drives `data_o`, and synthesis removes none of them.
 - **Output.** `"INT"`: each filter sums its products at full precision (2 × `MULT_WIDTH` + clog2(`NUM_TAPS`) bits). Its output, and `data_o`, is the top `MULT_WIDTH` bits of that sum. FP: the output is the rounded sum.
 - **Latency** from the sample register to the filter output is L = 1 + `MUL_LATENCY` + clog2(`NUM_TAPS`) × `ADD_LATENCY` clocks per filter; `fir_tb.sv` gives the exact timing model.
 - **Coefficients** are written one per clock: `coef_we_i` with `coef_filter_i`, `coef_tap_i`, `coef_chan_i` and `coef_i`. `coef_all_i` writes the value to every filter and tap at once, for the given channel. A filter with register coefficients ignores `coef_chan_i`. Writes take effect 3 clocks later. Coefficients power up undefined; load them before use.

### Floating point
`fir_fp_mul` and `fir_fp_add` are portable soft IEEE 754 operators, parameterized by exponent and fraction width, so FP32 and FP16 share the code. Each rounds to nearest, ties to even, and has a latency of 3 clocks. The significand product (24 × 24 or 11 × 11 bits) uses DSP blocks, and everything else is logic. They simplify the standard as follows:
 - Subnormal inputs are read as zero, and subnormal results flush to zero.
 - Overflow gives Inf.
 - Inf and NaN inputs give Inf; no NaN is produced.

Products and sums are rounded one operation at a time, in the adder tree's fixed pairing order. The testbench checks every result bit-exactly against a model of that order.

Families with hard floating-point DSP blocks (Arria 10, Stratix 10, Agilex) can later replace the soft operators inside the floating-point branch of `fir_mul.sv` and `fir_add.sv` with the native block, keeping the latency a parameter.

### Implementation
Each filter is a direct-form FIR time-multiplexed over `NUM_CHANNELS` channels (`fir_filter.sv`).
 - **Delay line.** The sample delay between taps is `NUM_CHANNELS` clocks. `fir_delay.sv` implements it as a circular buffer: a RAM of `NUM_CHANNELS` - 1 words with registered read and output, plus a register. It uses plain registers when `NUM_CHANNELS` ≤ 2.
 - **Coefficients.** A RAM of `NUM_CHANNELS` words per tap (`fir_ram.sv`) is read one clock ahead of its tap's sample.
 - **Multipliers.** `fir_mul.sv`: for `"INT"`, input and output registers around a `MULT_WIDTH` × `MULT_WIDTH` signed multiply, matching the DSP block registers.
 - **Sum.** The products go through a pipelined binary adder tree (`fir_add_tree.sv`).
 - **Shared pointers.** All RAMs of a filter share one channel counter and one pair of delay pointers. These, and the per-filter copies of the coefficient write registers, carry `dont_merge` so each filter drives only its own RAMs.
 - **Resource styles.** Memory and multiplier styles are Quartus synthesis attributes:
   - `ramstyle` is set on the memory in `fir_ram.sv`.
   - `multstyle` is set at module level on `fir_mult_dsp.sv` or `fir_mult_logic.sv`. It has to be at module level: Quartus applies `multstyle` to every instance of the module that contains it, so a per-instance setting would put every filter's multipliers in logic whenever one filter asked for it.

No vendor primitives are instantiated.

### Sizing a build
Per filter, with W the data width (`MULT_WIDTH`, 32 or 16):

| Resource | Count per filter |
| --- | --- |
| Multipliers | `NUM_TAPS` (W × W; FP: 24 × 24 or 11 × 11 significands) |
| Delay-line RAMs | `NUM_TAPS` - 1, each W bits × (`NUM_CHANNELS` - 1) words |
| Coefficient RAMs | `NUM_TAPS`, each W bits × `NUM_CHANNELS` words (none in register-coefficient filters) |
| Adders (`"INT"`) | `NUM_TAPS` - 1, (2W + clog2(`NUM_TAPS`)) bits each |

Each RAM takes one block as long as its depth fits the block at width W:

| Block | Depth at width ≤ 9/10 | ≤ 18/20 | ≤ 36/40 |
| --- | --- | --- | --- |
| M9K (MAX 10, Cyclone IV) | 1024 | 512 | 256 |
| M10K (Cyclone V) | 1024 | 512 | 256 |
| M20K (Arria 10, Stratix 10, Agilex) | 2048 | 1024 | 512 |

A filter with RAM coefficients therefore uses about 2 blocks per multiplier, and a register-coefficient filter about 1. To fill DSP blocks and RAM to the same fraction, make `NUM_FILTERS` × `NUM_TAPS` the target number of multipliers, then set `NUM_COEF_REG_FILTERS` so the block count matches. Deepening `NUM_CHANNELS` past one block's depth raises the ratio above 2. Logic is then filled with `NUM_LOGIC_MULT_FILTERS` and `NUM_LOGIC_RAM_FILTERS`, or with extra filters using both. Each family's DSP block holds a different number of W × W multipliers (for example, two 18 × 18 or one 27 × 27 per Cyclone V variable-precision block), so read the fitter's DSP count rather than assuming it.

Pins: 3W + clog2 of filters, taps and channels + 4, e.g. 75 for `MULT_WIDTH` = 18, 64 filters, 8 taps and 256 channels.

## Simulate
`sim/run.sh` compiles `src/` and `tb/` in Questa from `sim/gen/` and runs the testbench for the default parameters and for six more configurations:
 - a single tap, filter and channel;
 - register delay lines (2 channels);
 - a 3-word RAM delay line with 5 taps and register coefficients;
 - 27-bit samples mixing register and RAM coefficients with logic multipliers and memories;
 - FP32;
 - FP16.

It passes if every run prints `TEST PASSED`. The testbench first broadcasts coefficients, then overwrites about half of them individually. It then drives random samples: full-range integers, or normal floating-point numbers with magnitude in [2<sup>-3</sup>, 2<sup>4</sup>). On every clock it compares the output of every filter in the cascade against a cycle-accurate model. It needs `QUESTA_ROOTDIR` and `SALT_LICENSE_SERVER`; see [Tool setup](../README.md#tool-setup) in the root README.

`tb/fir_power_tb.sv` is not run by `sim/run.sh`. It is the stimulus for power estimation: `synth/build.sh --power-sim` (see [`synth/build.sh`](../synth/build.sh)) runs it on the fitted gate-level netlist of a build; without `--power-sim` the build's power is vectorless. It resets the design, loads one random coefficient per channel into every filter and tap with `coef_all_i` (taking `NUM_CHANNELS` clocks), and drives random samples for `NUM_CYCLES` clocks without checking. The Power Analyzer takes its toggle rates from the resulting VCD. The coefficient load falls inside the power window, so keep `NUM_CYCLES` (or the build's `power_sim_cycles`) much larger than `NUM_CHANNELS`.

Builds use the shared flow in [`synth/`](../synth/), which reads the timing constraints from `synth/fir.sdc`.

## Builds

| Family | Device | Parameters | Build |
| --- | --- | --- | --- |
| — | — | — | none yet |

## Ports

| Port | Direction | Description |
| --- | --- | --- |
| `sys_clk` | input | 50 MHz system clock |
| `sys_rst` | input | Active-high asynchronous reset |
| `data_i[W-1:0]` | input | Input sample, one per clock, channels interleaved |
| `coef_we_i` | input | Coefficient write enable |
| `coef_all_i` | input | Write every filter and tap (for `coef_chan_i`) |
| `coef_filter_i[FILTER_AW-1:0]` | input | Filter to write, clog2(`NUM_FILTERS`) bits (at least 1) |
| `coef_tap_i[TAP_AW-1:0]` | input | Tap to write, clog2(`NUM_TAPS`) bits (at least 1) |
| `coef_chan_i[CHAN_AW-1:0]` | input | Channel to write, clog2(`NUM_CHANNELS`) bits (at least 1) |
| `coef_i[W-1:0]` | input | Coefficient value |
| `data_o[W-1:0]` | output | Output of the last filter |
