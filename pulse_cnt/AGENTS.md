# AGENTS.md — `pulse_cnt`

## Project Overview

Family-independent pulse width counter with a read-only SPI interface. This directory holds the RTL (`src/`), testbench (`tb/`) and Questa simulation (`sim/`); Quartus builds are in `<family>_proj/pulse_cnt_<device>/` (listed in the Builds table of `README.md`).
Inherits all language, coding, clock/reset, and Quartus synthesis rules from the repository root `AGENTS.md`.
See `README.md` for the functional specification.

## Design Priority

- The smallest target, the MAX V 5M40Z, has only 40 logic elements. Use the simplest possible implementation: minimize registers and logic, and add no features, flags, or safety logic beyond what `README.md` specifies.
- Keep the RTL portable across families: no vendor primitives or family-specific attributes. Anything that must differ per family is a parameter; large devices are filled with `NUM_CHANNELS`, not by widening the counter.

## Deviations from Root Rules

- **No reset.** This design has no reset input and uses no asynchronous resets, including in the FSM/control logic. It relies on power-up register states; a `pulse_in` rising edge and `cs_n` assertion bring all state to a known value during normal operation.

## Tools

- **Simulator:** Questa Altera FPGA Edition-64 2025.2. Simulation scripts live in `sim/` and run with `sim/gen/` as the working directory. Testbenches may use non-synthesizable SystemVerilog 2012 that Questa supports. The testbench must pass for every parameter set run by `sim/run.sh`; keep a multi-channel run so crossed channels are caught.
- The RTL is synthesized with Quartus Prime Lite for MAX V (and Pro for Cyclone 10 GX and Agilex 3), so it must stay within the Lite SystemVerilog subset (see `maxv_proj/AGENTS.md`).
