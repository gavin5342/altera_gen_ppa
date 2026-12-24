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
| `LOGIC_MUL_LATENCY` | `MUL_LATENCY` | `MUL_LATENCY` of the logic-multiplier filters. For `"INT"`, 3 splits each logic multiplier into three shallower stages |
| `COEF_LOAD_CLOCKS` | 1 | Clocks per coefficient write. Each write field is presented over this many clocks, most significant chunk first, so the coefficient ports are 1/`COEF_LOAD_CLOCKS` as wide (for packages with few pins) |
| `OUT_WIDTH` | 0 | Width of `data_o`: the last filter's output XOR-folded to this many bits; 0 for the full width W |

`WIDTH`, `FILTER_AW`, `TAP_AW`, `CHAN_AW`, `FILTER_PW`, `TAP_PW`, `CHAN_PW`, `COEF_PW` and `OUT_W` also appear in the parameter list but are derived. Leave them at their defaults: Quartus Lite does not accept `localparam` there.

## Clock and reset
 - `sys_clk` is a free-running clock: 50 MHz in `synth/fir.sdc` by default, and each build's fit frequency when it is compiled (see [`synth/build.sh`](../synth/build.sh)).
 - `sys_rst` is an active-high asynchronous reset, assumed synchronized to `sys_clk` at the board level. It resets only the channel counter, the delay-line pointers and the coefficient write enables; the datapath has no reset.

## Operation
 - Every clock, `data_i` carries one sample. Samples are channel-interleaved: the k-th rising edge after `sys_rst` falls (k = 1, 2, ...) captures a sample of channel k mod `NUM_CHANNELS`, so a channel gets a new sample every `NUM_CHANNELS` clocks.
 - Filter f computes, per channel, y(n) = sum over k = 0 .. `NUM_TAPS`-1 of c<sub>f</sub>[k][channel] × x(n-k), where x(n-k) is that channel's sample k samples earlier (k × `NUM_CHANNELS` clocks).
 - **Cascade.** Filter 0 filters `data_i`. Filter f > 0 filters `data_i` XOR the output of filter f-1. For floating point only the fraction bits are XORed, so its input keeps the exponent of `data_i`. Every filter therefore feeds the last one, whose output drives `data_o`, and synthesis removes none of them.
 - **Output.** `"INT"`: each filter sums its products at full precision (2 × `MULT_WIDTH` + clog2(`NUM_TAPS`) bits). Its output is the top `MULT_WIDTH` bits of that sum. FP: the output is the rounded sum. `data_o` is the last filter's output, or with `OUT_WIDTH` > 0 that output XOR-folded: `data_o[j]` is the XOR of output bits j, j + `OUT_WIDTH`, j + 2 × `OUT_WIDTH`, ...
 - **Latency** from the sample register to the filter output is L = 1 + `MUL_LATENCY` + clog2(`NUM_TAPS`) × `ADD_LATENCY` clocks per filter (`LOGIC_MUL_LATENCY` in place of `MUL_LATENCY` for the logic-multiplier filters); `fir_tb.sv` gives the exact timing model.
 - **Coefficients** are written one per clock: `coef_we_i` with `coef_filter_i`, `coef_tap_i`, `coef_chan_i` and `coef_i`. `coef_all_i` writes the value to every filter and tap at once, for the given channel. A filter with register coefficients ignores `coef_chan_i`. Writes take effect 4 clocks later. Coefficients power up undefined; load them before use.
 - **Narrow coefficient ports.** With `COEF_LOAD_CLOCKS` = N > 1, one write takes N clocks: each of `coef_filter_i`, `coef_tap_i`, `coef_chan_i` and `coef_i` carries one chunk of its field per clock, most significant chunk first, and `coef_we_i` and `coef_all_i` are driven with the last chunk. A field of B bits is sent as N chunks of ceil(B / N) bits, zero-extended at the top.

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
 - **Coefficients.** A RAM of `NUM_CHANNELS` words per tap (`fir_ram.sv`) is read two clocks ahead of its tap's sample, through an output register. Each tap's write enable is decoded into a register.
 - **Multipliers.** `fir_mul.sv`: for `"INT"` in DSP blocks, input and output registers around a `MULT_WIDTH` × `MULT_WIDTH` signed multiply, matching the DSP block registers. In logic (`fir_mult_logic.sv`), up to three of the stages are inside the multiplier instead of an input register: the coefficient is split into 2 (latency 2) or 4 (latency 3) slices, the first stage registers the sample times each slice, and each later stage adds pairs. Logic multipliers otherwise set the Fmax of a build that mixes them with DSP blocks.
 - **Sum.** The products go through a pipelined binary adder tree (`fir_add_tree.sv`).
 - **Pointers.** Each tap has its own channel counter and pair of delay pointers, and each filter its own copy of the coefficient write registers, all with `dont_merge`. The fitter packs RAMs that share a clock and address nets into one memory block, so with shared counters a filter's delay lines would fill a fraction of the blocks counted below.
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

A filter with RAM coefficients therefore uses about 2 blocks per multiplier, and a register-coefficient filter about 1. To fill DSP blocks and RAM to the same fraction, make `NUM_FILTERS` × `NUM_TAPS` the target number of multipliers, then set `NUM_COEF_REG_FILTERS` so the block count matches. Deepening `NUM_CHANNELS` past one block's depth raises the ratio above 2. Logic is then filled with `NUM_LOGIC_MULT_FILTERS` and `NUM_LOGIC_RAM_FILTERS`, or with extra filters using both. Each family's DSP block holds a different number of W × W multipliers (for example, two 18 × 18 or one 27 × 27 per Cyclone V variable-precision block), so read the fitter's DSP count rather than assuming it. On Cyclone V, Quartus merges each pair of INT8 multipliers with the first adder of the tree into one block (sum-of-two mode), so a block holds two 8 × 8 multipliers, not the three independent 9 × 9 the block supports. Cyclone 10 GX also holds two per block, and Agilex 3 and Agilex 5 four, so on these 80% of the DSP blocks needs more filters than 80% of the M20Ks can serve: the extra DSP filters use logic delay lines (`NUM_LOGIC_RAM_FILTERS` above `NUM_LOGIC_MULT_FILTERS`).

Pins: W (`data_i`) + the coefficient ports + `OUT_W` (`data_o`) + 4, where each coefficient port is ceil(B / `COEF_LOAD_CLOCKS`) for its field width B (W, and clog2 of filters, taps and channels, each at least 1). For example, 75 for `MULT_WIDTH` = 18, 64 filters, 8 taps and 256 channels; 18 for the 10M02 build (INT8, `COEF_LOAD_CLOCKS` = 8, `OUT_WIDTH` = 2).

## Simulate
`sim/run.sh` compiles `src/` and `tb/` in Questa from `sim/gen/` and runs the testbench for the default parameters and for seven more configurations:
 - a single tap, filter and channel;
 - register delay lines (2 channels);
 - a 3-word RAM delay line with 5 taps and register coefficients;
 - 27-bit samples mixing register and RAM coefficients with logic multipliers and memories;
 - FP32;
 - FP16;
 - INT8 with coefficients loaded over 3 clocks and `data_o` folded to 3 bits.

It passes if every run prints `TEST PASSED`. The testbench first broadcasts coefficients, then overwrites about half of them individually. It then drives random samples: full-range integers, or normal floating-point numbers with magnitude in [2<sup>-3</sup>, 2<sup>4</sup>). On every clock it compares the output of every filter in the cascade, and `data_o`, against a cycle-accurate model. It needs `QUESTA_ROOTDIR` and `SALT_LICENSE_SERVER`; see [Tool setup](../README.md#tool-setup) in the root README.

`tb/fir_power_tb.sv` is not run by `sim/run.sh`. It is the stimulus for power estimation: `synth/build.sh --power-sim` (see [`synth/build.sh`](../synth/build.sh)) runs it on the fitted gate-level netlist of a build; without `--power-sim` the build's power is vectorless. It resets the design, loads one random coefficient per channel into every filter and tap with `coef_all_i` (taking `NUM_CHANNELS` × `COEF_LOAD_CLOCKS` clocks), and drives random samples for `NUM_CYCLES` clocks without checking. The Power Analyzer takes its toggle rates from the resulting VCD. The coefficient load falls inside the power window, so keep `NUM_CYCLES` (or the build's `power_sim_cycles`) much larger than `NUM_CHANNELS`.

Builds use the shared flow in [`synth/`](../synth/), which reads the timing constraints from [`synth/fir.sdc`](../synth/fir.sdc) and, for vectorless power estimation, the toggle rates in [`synth/fir_power.tcl`](../synth/fir_power.tcl): 50% on `data_i` (a random sample every clock) and 0% on the static coefficient and reset inputs.

## Builds

All INT8 (`MULT_WIDTH` = 8), sized to about 80% of the DSP multipliers, block RAM and logic; "logic filters" build their multipliers and delay lines from logic. Each build's README gives the full parameters and utilization.

| Family | Device | Parameters | Build |
| --- | --- | --- | --- |
| Cyclone IV E | EP4CE10U14I7 | 10 filters × 6 taps, 12 channels; 4 logic filters | [`cyclone4e_proj/fir_ep4ce10`](../cyclone4e_proj/fir_ep4ce10/) |
| Cyclone IV E | EP4CE115F23C7 | 82 filters × 8 taps, 16 channels; 29 logic filters | [`cyclone4e_proj/fir_ep4ce115`](../cyclone4e_proj/fir_ep4ce115/) |
| Cyclone V | 5CEFA4M13C6 | 32 filters × 8 taps, 16 channels; 16 logic filters | [`cyclone5_proj/fir_5cefa4`](../cyclone5_proj/fir_5cefa4/) |
| Cyclone V | 5CEFA9U19C7 | 178 filters × 8 taps, 16 channels; 110 logic filters | [`cyclone5_proj/fir_5cefa9`](../cyclone5_proj/fir_5cefa9/) |
| MAX 10 | 10M02DCV36C7G | 4 filters × 6 taps, 9 channels; coefficients over 8 clocks, 2-bit `data_o` | [`max10_proj/fir_10m02`](../max10_proj/fir_10m02/) |
| MAX 10 | 10M50DAF256I6G | 38 filters × 8 taps, 16 channels; 9 logic filters | [`max10_proj/fir_10m50`](../max10_proj/fir_10m50/) |
| Cyclone 10 GX | 10CX220YU484E6G | 114 filters × 8 taps, 16 channels; 76 logic filters | [`cyclone10gx_proj/fir_10cx220`](../cyclone10gx_proj/fir_10cx220/) |
| Agilex 3 | A3CY065BM12AE6S | 42 filters × 8 taps, 16 channels; 5 logic filters, 17 with logic delay lines | [`agilex3_proj/fir_a3cy065`](../agilex3_proj/fir_a3cy065/) |
| Agilex 3 | A3CW135BM16AE6S | 82 filters × 8 taps, 16 channels; 9 logic filters, 33 with logic delay lines; coefficients over 2 clocks | [`agilex3_proj/fir_a3cw135`](../agilex3_proj/fir_a3cw135/) |
| Agilex 5E group B | A5EA007BB15AE4S | 42 filters × 8 taps, 16 channels; 5 logic filters, 17 with logic delay lines | [`agilex5_proj/fir_a5ea007`](../agilex5_proj/fir_a5ea007/) |
| Agilex 5E group B | A5EC013BM16AE4S | 84 filters × 8 taps, 16 channels; 9 logic filters, 35 with logic delay lines; coefficients over 2 clocks | [`agilex5_proj/fir_a5ec013`](../agilex5_proj/fir_a5ec013/) |
| Agilex 5E group A | A5EC065AB23AE1V | 392 filters × 8 taps, 16 channels; 54 logic filters, 154 with logic delay lines | [`agilex5_proj/fir_a5ec065`](../agilex5_proj/fir_a5ec065/) |

## Ports

| Port | Direction | Description |
| --- | --- | --- |
| `sys_clk` | input | System clock |
| `sys_rst` | input | Active-high asynchronous reset |
| `data_i[W-1:0]` | input | Input sample, one per clock, channels interleaved |
| `coef_we_i` | input | Coefficient write enable |
| `coef_all_i` | input | Write every filter and tap (for `coef_chan_i`) |
| `coef_filter_i[FILTER_PW-1:0]` | input | Filter to write, clog2(`NUM_FILTERS`) bits (at least 1), in `COEF_LOAD_CLOCKS` chunks |
| `coef_tap_i[TAP_PW-1:0]` | input | Tap to write, clog2(`NUM_TAPS`) bits (at least 1), in `COEF_LOAD_CLOCKS` chunks |
| `coef_chan_i[CHAN_PW-1:0]` | input | Channel to write, clog2(`NUM_CHANNELS`) bits (at least 1), in `COEF_LOAD_CLOCKS` chunks |
| `coef_i[COEF_PW-1:0]` | input | Coefficient value, W bits, in `COEF_LOAD_CLOCKS` chunks |
| `data_o[OUT_W-1:0]` | output | Output of the last filter, XOR-folded to `OUT_WIDTH` bits if set |
