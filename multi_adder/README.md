# MULTI ADDER
This project is a parameterizable chain of adders. It keeps every adder busy on every clock, so it measures the power of a device doing the theoretical maximum number of adds per clock (see energy efficiency in [`docs/results.md`](../docs/results.md)). It is family-independent: the RTL, testbench and simulation live here, and each FPGA family has its own Quartus build (see [Builds](#builds)).

## Parameters

| Parameter | Default | Description |
| --- | --- | --- |
| `WIDTH` | 8 | Width of the input vector and of every adder |
| `NUM_ADDERS` | 4 | Number of adders |
| `NUM_OUTPUTS` | `NUM_ADDERS` | Number of adders, counted from the last, whose MSB drives a pin |
| `PIPE_INTERVAL` | 0 | A pipeline register between adder k and adder k+1 after every `PIPE_INTERVAL`-th adder (k+1 a multiple of `PIPE_INTERVAL`); 0: none |

## Clock and reset
 - `sys_clk` is a free-running clock: 50 MHz in normal use, up to the build's Fmax for the energy-per-add benchmark.
 - There is no reset pin. The design is datapath only; the outputs are valid from `NUM_ADDERS + 1` clocks after the inputs start toggling.

## Operation
 - Every rising edge of `sys_clk` stores the full `WIDTH`-bit input `data_i` as V(n).
 - Adder k (k = 0 .. `NUM_ADDERS`-1) computes the sum of the k+2 most recent vectors:
   - adder 0: V(n) + V(n-1)
   - adder 1: V(n) + V(n-1) + V(n-2)
   - adder `NUM_ADDERS`-1: V(n) + V(n-1) + ... + V(n-`NUM_ADDERS`)
 - With `PIPE_INTERVAL` > 0, the adder after a pipeline register adds V(n) to the previous adder's sum from one clock earlier, so from there on every term is one vector older (e.g. with `PIPE_INTERVAL` = 2, adder 2 is V(n) + V(n-2) + V(n-3) + V(n-4)). The number of adds per clock is the same.
 - Every adder is `WIDTH` bits wide and wraps on overflow (modulo 2^`WIDTH`).
 - `msb_o[j]` is the MSB (bit `WIDTH`-1) of adder `NUM_ADDERS`-`NUM_OUTPUTS`+j, so with the default `NUM_OUTPUTS` = `NUM_ADDERS`, `msb_o[k]` is the MSB of adder k. The MSBs are the only outputs, so the adders are not optimized away while using few pins.
 - Every adder feeds the next, so the last adder depends on all of them. On devices with fewer I/O pins than adders, set `NUM_OUTPUTS` lower: only the last adders drive pins, and none are removed.
 - Latency: one register stage. After a rising edge, `msb_o` includes the vector sampled on that edge as its newest term, V(n).

### Implementation
The chain is built in transposed form: adder 0 adds V(n), taken straight from the `data_i` pins, to the stored V(n-1), and every later adder adds V(n) to the registered sum of the adder before it. This gives exactly the sums above while storing only V(n-1) instead of a history of `NUM_ADDERS` + 1 input vectors, and every adder is a single `WIDTH`-bit carry chain ending in a register, so the chain length does not limit Fmax.

`PIPE_INTERVAL` adds a register with no logic between segments of adders. The Fitter can place it anywhere along the route to the next adder, so a long hop between adjacent adders (e.g. across a column of hard blocks) is split in two. It costs `WIDTH` registers per `PIPE_INTERVAL` adders. On Cyclone V and Cyclone 10 GX, where such hops limit Fmax, `PIPE_INTERVAL` = 2 raised it by about 10%, but the registers toggle every clock and raised energy per add at Fmax by 18-25%, so no build uses it. A register after every adder did not fit the 80%-full device, and intervals of 8 or more did not help (see the builds' `build.tcl`).

Resources: `NUM_ADDERS` × `WIDTH` LEs for the adders (each adder register packs into its own LE) plus `WIDTH` registers for V(n-1). For the defaults that is 32 + 8 = 40 LEs, exactly the MAX V 5M40Z. `data_i` is not registered before the adders because that would need another `WIDTH` LEs; as a result the input delay of `data_i` counts against the pin-to-adder-register path.

## Simulate
`sim/run.sh` compiles `src/` and `tb/` in Questa from `sim/gen/` and runs the testbench for the default parameters, `WIDTH=2 NUM_ADDERS=1`, `WIDTH=10 NUM_ADDERS=5`, `WIDTH=8 NUM_ADDERS=20 NUM_OUTPUTS=3`, the same with `PIPE_INTERVAL=4`, and `WIDTH=4 NUM_ADDERS=6 PIPE_INTERVAL=1`. It passes if every run prints `TEST PASSED`. The testbench compares `msb_o` against a model of the sums for directed (all zeros, all ones, alternating) and random input vectors. It needs `QUESTA_ROOTDIR` and `SALT_LICENSE_SERVER`; see [Tool setup](../README.md#tool-setup) in the root README.

`tb/multi_adder_power_tb.sv` is not run by `sim/run.sh`. It is the stimulus for power estimation: `synth/build.sh --power-sim` (see [`synth/build.sh`](../synth/build.sh)) runs it on the fitted gate-level netlist of a build, driving random `data_i` for 1000 clocks without checking, and the Power Analyzer takes its toggle rates from the resulting VCD. Without `--power-sim` the builds use vectorless estimates with a 50% input toggle rate ([`multi_adder_power.tcl`](../synth/multi_adder_power.tcl)); see [Power estimation method](../docs/results.md#power-estimation-method) for how the two compare. The two agree within 4%, so the builds report vectorless power, and the power testbench is kept only to reproduce that comparison.

## Builds

| Family | Device | Parameters | Build |
| --- | --- | --- | --- |
| MAX V | 5M40ZM64C4N | `WIDTH` = 8, `NUM_ADDERS` = 4, `NUM_OUTPUTS` = 4 | [`maxv_proj/multi_adder_5m40`](../maxv_proj/multi_adder_5m40/) |
| MAX V | 5M2210ZF256C4N | `WIDTH` = 8, `NUM_ADDERS` = 221, `NUM_OUTPUTS` = 16 | [`maxv_proj/multi_adder_5m2210`](../maxv_proj/multi_adder_5m2210/) |
| Cyclone IV E | EP4CE10U14I7 | `WIDTH` = 8, `NUM_ADDERS` = 1280, `NUM_OUTPUTS` = 16 | [`cyclone4e_proj/multi_adder_ep4ce10`](../cyclone4e_proj/multi_adder_ep4ce10/) |
| Cyclone IV E | EP4CE115F23C7 | `WIDTH` = 8, `NUM_ADDERS` = 14300, `NUM_OUTPUTS` = 16 | [`cyclone4e_proj/multi_adder_ep4ce115`](../cyclone4e_proj/multi_adder_ep4ce115/) |
| Cyclone V | 5CEFA4M13C6 | `WIDTH` = 8, `NUM_ADDERS` = 3690, `NUM_OUTPUTS` = 16 | [`cyclone5_proj/multi_adder_5cefa4`](../cyclone5_proj/multi_adder_5cefa4/) |
| Cyclone V | 5CEFA9U19C7 | `WIDTH` = 8, `NUM_ADDERS` = 22700, `NUM_OUTPUTS` = 16 | [`cyclone5_proj/multi_adder_5cefa9`](../cyclone5_proj/multi_adder_5cefa9/) |
| MAX 10 | 10M02DCV36C7G | `WIDTH` = 8, `NUM_ADDERS` = 285, `NUM_OUTPUTS` = 10 | [`max10_proj/multi_adder_10m02`](../max10_proj/multi_adder_10m02/) |
| MAX 10 | 10M50DAF256I6G | `WIDTH` = 8, `NUM_ADDERS` = 6215, `NUM_OUTPUTS` = 16 | [`max10_proj/multi_adder_10m50`](../max10_proj/multi_adder_10m50/) |
| Cyclone 10 GX | 10CX220YU484E6G | `WIDTH` = 8, `NUM_ADDERS` = 15900, `NUM_OUTPUTS` = 16 | [`cyclone10gx_proj/multi_adder_10cx220`](../cyclone10gx_proj/multi_adder_10cx220/) |
| Agilex 3 | A3CY065BM12AE6S | `WIDTH` = 8, `NUM_ADDERS` = 4680, `NUM_OUTPUTS` = 16 | [`agilex3_proj/multi_adder_a3cy065`](../agilex3_proj/multi_adder_a3cy065/) |
| Agilex 3 | A3CW135BM16AE6S | `WIDTH` = 8, `NUM_ADDERS` = 9150, `NUM_OUTPUTS` = 16 | [`agilex3_proj/multi_adder_a3cw135`](../agilex3_proj/multi_adder_a3cw135/) |
| Agilex 5E group B | A5EA007BB15AE4S | `WIDTH` = 8, `NUM_ADDERS` = 4678, `NUM_OUTPUTS` = 16 | [`agilex5_proj/multi_adder_a5ea007`](../agilex5_proj/multi_adder_a5ea007/) |
| Agilex 5E group B | A5EC013BM16AE4S | `WIDTH` = 8, `NUM_ADDERS` = 9356, `NUM_OUTPUTS` = 16 | [`agilex5_proj/multi_adder_a5ec013`](../agilex5_proj/multi_adder_a5ec013/) |
| Agilex 5E group A | A5EC065AB23AE1V | `WIDTH` = 8, `NUM_ADDERS` = 44440, `NUM_OUTPUTS` = 16 | [`agilex5_proj/multi_adder_a5ec065`](../agilex5_proj/multi_adder_a5ec065/) |

## Ports

| Port | Direction | Description |
| --- | --- | --- |
| `sys_clk` | input | System clock: 50 MHz, or up to the build's Fmax |
| `data_i[WIDTH-1:0]` | input | Input vector, synchronous to `sys_clk` |
| `msb_o[NUM_OUTPUTS-1:0]` | output | MSB of each of the last `NUM_OUTPUTS` adders |
