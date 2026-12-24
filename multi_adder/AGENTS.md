# AGENTS.md — `multi_adder`

## Project Overview

Family-independent, parameterizable chain of registered adders, used to measure power with every adder busy on every clock. This directory holds the RTL (`src/`), testbench (`tb/`) and Questa simulation (`sim/`); Quartus builds are in `<family>_proj/multi_adder_<device>/` (listed in the Builds table of `README.md`).
Inherits all language, coding, clock/reset, and Quartus synthesis rules from the repository root `AGENTS.md`.
See `README.md` for the functional specification.

## Design Priority

- The purpose is to measure power and Fmax for `NUM_ADDERS` × `WIDTH`-bit adds per clock. Keep exactly one `WIDTH`-bit adder per stage, every adder registered, and add no features or control logic beyond what `README.md` specifies.
- Do not let synthesis remove or merge adders: the last adder must always drive an output (`msb_o`), which keeps every earlier adder in the chain. Use `NUM_OUTPUTS` when a device has fewer pins than adders.
- Pipeline registers between adders (`PIPE_INTERVAL`) are allowed: they carry no logic, so every stage still has exactly one adder. Use them on a build only when a seed sweep of trial fits shows a gain larger than the fit-to-fit spread and the user accepts the higher energy per add (they toggle every clock); on Cyclone V and Cyclone 10 GX the user chose not to use them.
- Keep the RTL portable across families: no vendor primitives or family-specific attributes. Size each family's build with the `WIDTH` and `NUM_ADDERS` parameters.

## Deviations from Root Rules

- **No reset.** This design is datapath only and has no reset input.

## Tools

- **Simulator:** Questa Altera FPGA Edition-64 2025.2. Simulation scripts live in `sim/` and run with `sim/gen/` as the working directory. Testbenches may use non-synthesizable SystemVerilog 2012 that Questa supports. The testbench must pass for every parameter set run by `sim/run.sh`.
- The RTL is synthesized with Quartus Prime Lite for MAX V (and Pro for Cyclone 10 GX and Agilex 3), so it must stay within the Lite SystemVerilog subset (see `maxv_proj/AGENTS.md`).
