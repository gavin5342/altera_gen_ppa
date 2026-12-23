# MULTI ADDER
This project is a parameterizable chain of adders to implement in MAX V. It keeps every adder busy on every clock, so it measures the power of a device doing the theoretical maximum number of adds per clock (see energy efficiency in [`docs/results.md`](../../docs/results.md)).

## Target device
5M40ZM64C4N. The default configuration uses all 40 LEs.

## Parameters

| Parameter | Default | Description |
| --- | --- | --- |
| `WIDTH` | 8 | Width of the input vector and of every adder |
| `NUM_ADDERS` | 4 | Number of adders |

## Clock and reset
 - `sys_clk` is a 50 MHz free-running oscillator.
 - There is no reset pin. The design is datapath only; the outputs are valid from `NUM_ADDERS + 1` clocks after the inputs start toggling.

## Operation
 - Every rising edge of `sys_clk` stores the full `WIDTH`-bit input `data_i` as V(n).
 - Adder k (k = 0 .. `NUM_ADDERS`-1) computes the sum of the k+2 most recent vectors:
   - adder 0: V(n) + V(n-1)
   - adder 1: V(n) + V(n-1) + V(n-2)
   - adder `NUM_ADDERS`-1: V(n) + V(n-1) + ... + V(n-`NUM_ADDERS`)
 - Every adder is `WIDTH` bits wide and wraps on overflow (modulo 2^`WIDTH`).
 - `msb_o[k]` is the MSB (bit `WIDTH`-1) of adder k. It is the only output, so the adders are not optimized away while using few pins.
 - Latency: one register stage. After a rising edge, `msb_o` includes the vector sampled on that edge as its newest term, V(n).

### Implementation
The chain is built in transposed form: adder 0 adds V(n), taken straight from the `data_i` pins, to the stored V(n-1), and every later adder adds V(n) to the registered sum of the adder before it. This gives exactly the sums above while storing only V(n-1) instead of a history of `NUM_ADDERS` + 1 input vectors, and every adder is a single `WIDTH`-bit carry chain ending in a register, so the chain length does not limit Fmax.

Resources: `NUM_ADDERS` × `WIDTH` LEs for the adders (each adder register packs into its own LE) plus `WIDTH` registers for V(n-1). For the defaults that is 32 + 8 = 40 LEs, exactly the 5M40Z. `data_i` is not registered before the adders because that would need another `WIDTH` LEs; as a result the input delay of `data_i` counts against the pin-to-adder-register path.

Trial fits on the 5M40Z with 4 adders: `WIDTH` = 10 needs 50 LEs with this structure (60 with a registered input), and `WIDTH` = 8 with a registered input needs 48, so none of those fit.

## Build and simulate
Before running the scripts, set these environment variables for your machine:

| Variable | Used by | Example |
| --- | --- | --- |
| `QUARTUS_ROOTDIR` | `synth/build.sh` | `/opt/altera/qlite_25_1/quartus` |
| `QUESTA_ROOTDIR` | `sim/run.sh` | `/opt/altera/qpro/questa_fe` |
| `SALT_LICENSE_SERVER` | `sim/run.sh` (Questa license) | `1717@licserver` |

Questa 2025.2 reads its license from `SALT_LICENSE_SERVER`; setting only `LM_LICENSE_FILE` is not enough. Quartus Prime Lite needs no license.

The scripts run the tools from `$QUARTUS_ROOTDIR/bin` and `$QUESTA_ROOTDIR/bin` rather than whatever is first on `PATH`, and stop with an error if a variable is missing. A convenient way to set them is a `setup_env.sh` at the repository root that exports them, run with `source setup_env.sh`. That file is machine-specific and ignored by git.

 - Simulate: `sim/run.sh`. It compiles `src/` and `tb/` in Questa from `sim/gen/` and runs the testbench for the default parameters, `WIDTH=2 NUM_ADDERS=1` and `WIDTH=10 NUM_ADDERS=5`. It passes if every run prints `TEST PASSED`. The testbench compares `msb_o` against a model of the sums for directed (all zeros, all ones, alternating) and random input vectors.
 - Build: `synth/build.sh`. It creates the Quartus project in `synth/gen/` from `synth/create_project.tcl`, runs a full compile, timing analysis and the Power Analyzer (typical device, Tj = 70 °C, 50% input toggle rate for random `data_i`; report in `synth/gen/output_files/multi_adder.pow.summary`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. The programming file is `synth/gen/output_files/multi_adder.pof`.

Everything under `gen/` is generated and not tracked. `synth/create_project.tcl` is the tracked source for the `.qsf`; back-annotated pin locations go there.

The I/O delays in `synth/multi_adder.sdc` are placeholders (5 ns source clock-to-out, 5 ns sink setup, 0 ns hold) until the devices driving `data_i` and reading `msb_o` are chosen.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into the `.qsf` later.

| Pin | Direction | Description |
| --- | --- | --- |
| `sys_clk` | input | 50 MHz system clock |
| `data_i[WIDTH-1:0]` | input | Input vector, synchronous to `sys_clk` |
| `msb_o[NUM_ADDERS-1:0]` | output | MSB of each adder |
