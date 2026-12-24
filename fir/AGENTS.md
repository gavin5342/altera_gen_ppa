# AGENTS.md — `fir`

## Project Overview

Family-independent, parameterizable cascade of multichannel FIR filters, used to measure power and Fmax with a device's DSP blocks, block RAM and logic all busy on every clock. This directory holds the RTL (`src/`), testbench (`tb/`) and Questa simulation (`sim/`); Quartus builds go in `<family>_proj/fir_<device>/` (Cyclone IV E, Cyclone V, MAX 10, Cyclone 10 GX and Agilex 3; see the Builds table in `README.md`).
Inherits all language, coding, clock/reset, and Quartus synthesis rules from the repository root `AGENTS.md`.
See `README.md` for the functional specification and for sizing a build.

## Design Priority

- The purpose is to fill a device to a target utilization (around 80% of DSP blocks and block RAM) with work that toggles every clock. Every multiplier multiplies and every delay-line RAM is written and read on every clock; keep it that way when changing the design.
- Do not let synthesis remove or merge filters. Each filter's input mixes in the previous filter's output, and the last filter drives `data_o`. Coefficients are loaded at run time, never constants, so multipliers cannot be reduced to shifts and adds. The per-filter counters and coefficient write registers carry `dont_merge`.
- Keep one set of counters per tap. The fitter packs RAMs that share a clock and address nets into one memory block, so shared pointers would put a filter's delay lines in a fraction of the blocks and break the one-block-per-RAM sizing.
- Resource usage is set only through parameters: the per-filter counts `NUM_LOGIC_MULT_FILTERS`, `NUM_LOGIC_RAM_FILTERS` and `NUM_COEF_REG_FILTERS`, plus `RAM_STYLE` for the family's block RAM (M9K, M10K or M20K). Pin count is set through `COEF_LOAD_CLOCKS` and `OUT_WIDTH`. Add new knobs the same way rather than per-build code.
- Logic-multiplier filters fill logic, so they must not set Fmax: builds use `LOGIC_MUL_LATENCY` 3, which splits each logic multiplier into three stages without changing the DSP filters.
- Size builds to about 80% of the DSP multipliers, block RAM and logic (check all three in the fit report), then fit for speed as in the root `AGENTS.md`. On Cyclone V count DSP blocks, not multipliers: Quartus puts two INT8 multipliers and an adder in each block (two per block on Cyclone 10 GX, four on Agilex 3).
- Floating point (FP32, FP16) is portable soft logic today. When a family with hard floating-point DSP is added, put the native implementation behind the floating-point branch of `fir_mul.sv` / `fir_add.sv`, keep the latency a parameter, and keep `fir_tb.sv`'s bit-exact model passing.

## Deviations from Root Rules

- **Quartus attributes.** Unlike `multi_adder` and `pulse_cnt`, this design uses the Quartus `ramstyle`, `multstyle` and `dont_merge` attributes, because selecting RAM and DSP resources is its purpose. It still instantiates no vendor primitives or IP.
- **Reset.** `sys_rst` resets only control state (channel counter, delay pointers, coefficient write enables). The datapath, RAMs and coefficients have no reset.

## Quartus Lite Constraints (verified with Quartus Prime Lite 25.1std)

- No `localparam` in the module parameter port list (error 10170). Parameters derived for port widths are ordinary parameters documented as "leave at the default".
- No elaboration-time `$error` in generate blocks (error 10170). Reject bad parameter values by instantiating a module that does not exist (see `fir_ram.sv`).
- Attribute values must be literals, so each `ramstyle` needs its own generate branch.
- `multstyle` applies to every instance of the module that contains it, whatever its parameters. Per-instance DSP or logic multipliers therefore need the separate modules `fir_mult_dsp` and `fir_mult_logic`, each with the attribute at module level.
- String parameters are untyped (`parameter RAM_STYLE = "AUTO"`) and compared with `==`; `set_parameter -name RAM_STYLE M9K` and `vsim -gRAM_STYLE=M9K` both work unquoted.

## Tools

- **Simulator:** Questa Altera FPGA Edition-64 2025.2. Simulation scripts live in `sim/` and run with `sim/gen/` as the working directory. Testbenches may use non-synthesizable SystemVerilog 2012 that Questa supports. The testbench must pass for every parameter set run by `sim/run.sh`; keep at least one floating-point run per format, and one run that mixes the per-filter knobs.
- The RTL is synthesized with Quartus Prime Lite (MAX 10, Cyclone IV E, Cyclone V), so it must stay within the Lite SystemVerilog subset (see `maxv_proj/AGENTS.md` and the constraints above). Families that need Quartus Prime Pro (Arria 10 onwards) must also compile in Pro; the Cyclone 10 GX and Agilex 3 builds compile unchanged in Quartus Prime Pro 26.3.
