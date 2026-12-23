# Creation

How `altera_gen_ppa` came to be, over one day: Wednesday 23 December 2026. One engineer, three AI agent sessions, and a question: across the generations of Altera FPGA families, how much work does each one do, and at what cost in power?

## Morning: rules before code

The repository began at 09:04 as an empty initial commit. Before any hardware was written, the first agent session was asked to write down how hardware would be written. The result was the root [`AGENTS.md`](AGENTS.md):

- SystemVerilog 2012 that must compile in Quartus.
- `` `default_nettype none `` in every file, to turn typos into errors.
- Every port declared with both direction and type.
- Clocks suffixed `_clk` and resets `_rst`, active high.
- Asynchronous resets only where state really must start known, because unreset datapaths route better on Altera parts.

The same session settled that nested projects inherit these rules and override them locally. It also added a `.gitignore` for generated `gen/` directories, and brought in Altera's published agent skills for project creation and timing-constraint closure (commit "set up project, add skills from Altera website").

> **By the numbers:** about 30 minutes (09:44-10:15) · about 25 AI steps · about 20K new tokens, 0.5M processed · without AI: about half a day.

## The first design: a pulse counter in 40 logic elements

The first target was deliberately tiny: the MAX V 5M40Z, a CPLD with 40 logic elements. The design was a pulse-width counter read over SPI. Before writing any RTL, the agent was asked what in the spec was ambiguous, and the engineer answered each point:

- The SPI clock is the system clock; use the most widely supported mode; the interface is read-only, for one 8-bit register.
- The clock is 50 MHz. There is no reset: the design relies on power-up state, since a pulse or chip select brings everything to a known value anyway.
- The counter saturates. The readback is N-1, because the double-registered input cannot see a pulse shorter than one clock.
- The readback is undefined until the first pulse, which covers the power-up ambiguity.
- I/O is 3.3 V LVCMOS, with pin placement left to Quartus and back-annotated later.

The tool versions were pinned: Quartus Prime Lite 25.1std and Questa Altera FPGA Edition 2025.2. Machine-specific paths went into an untracked `setup_env.sh`, and the README told the next person to write their own. At 11:08 "Pulse count MAX V project" was committed.

> **By the numbers:** about 55 minutes (10:15-11:08) · about 45 AI steps · about 80K new tokens, 2-3M processed · without AI: 1-2 days for the RTL, SPI interface, testbench and scripts.

## Late morning: how to show the results

The second agent session, which ran for the rest of the day, started with presentation. Should results be a GitHub Pages site? No: a Markdown file that GitHub renders is simpler, so results live in [`docs/results.md`](docs/results.md). Plots come from Python and matplotlib, always saved as a light and a dark SVG, and embedded with a `<picture>` element so GitHub shows the one matching the reader's theme. That became a rule in `AGENTS.md`, later tightened so that unchanged data gives byte-identical SVGs.

The Quartus MCP server was added so the agents could search Altera documentation. It was restricted to its `search*` tools for anything built with Quartus Lite, because its project and compile tools drive Quartus Prime Pro.

> **By the numbers:** about 35 minutes (11:20-11:54) · about 20 AI steps · about 25K new tokens, 0.5M processed · without AI: about a day to set up the plotting and documentation pipeline.

## Midday: what counts as work?

To compare families fairly, the engineer needed a unit of work. Is an 8-bit add a fair operation to count on a device built from 4-input LUTs? They decided against putting a multiplier in a 5M40: "a pretty crazy thing to do". The results table started as hand-filled MAX V figures, then moved to a CSV and a generator script, so Python could read the numbers and the table would never be edited by hand.

Along the way the metric sharpened. Energy efficiency became the energy per operation at the *theoretical maximum* number of operations the device can perform at a practical clock: fill the device with 8-bit adders and divide total power by adds per second. The 40 LEs of a 5M40 hold four 8-bit adders. That needed a design built for the purpose, so `multi_adder` was born: a parameterizable chain of registered adders in transposed form. Adder k sums the last k+2 input vectors, and only the adder MSBs reach pins, so nothing can be optimized away.

> **By the numbers:** about 50 minutes (11:54-12:46), including the first power analysis and the `pulse_cnt` test fixes · about 65 AI steps · about 140K new tokens, 5-7M processed · without AI: 2-3 days.

## Afternoon: from one device to a family

At about 12:50 came the first big restructure. The engineer realized they wanted a few test designs reused across many families, not one project per device. The RTL, testbenches and simulation moved to the repository root (`pulse_cnt/`, `multi_adder/`). Each family kept only its Quartus build directories, named `<design>_<device>` (commit "change structure to support project reuse in multiple FPGAs").

Builds for the larger MAX V 5M2210ZF256 followed, sized to 80-100% of the device: 221 8-bit adders and 50 15-bit pulse-counter channels. They were committed at 13:11 as "add 5m2210 results".

The method kept tightening after that:

- **Fmax.** The adder's data inputs and MSB outputs became false paths, so Fmax measures the adders rather than board I/O. The MAX V parts reached 114-171 MHz.
- **Two efficiency figures.** "Conservative" uses 50 MHz; "max" re-runs the Power Analyzer at each build's measured Fmax. The engineer asked whether total power had really scaled with frequency, and that check made re-running at Fmax a requirement.
- **Realistic power.** Power moved from vectorless estimates to gate-level simulation. `synth/build.sh` simulates each fitted netlist with random data, with SDF timing where Quartus writes it, and feeds the Power Analyzer a VCD. The build fails if any node's toggle rate did not come from the simulation.
- **Shared flow.** Anything two builds would share moved into a top-level [`synth/`](synth/) directory: project settings, Power Analyzer conditions, constraints, build steps and checks. A build directory shrank to one `build.tcl` holding the device and parameters.

For MAX V the result was 93.1 pJ per add on the 5M40, falling to 35.1 pJ on the 5M2210 (about 34 pJ at Fmax). The larger device is more efficient because its static power is spread over far more adds.

> **By the numbers:** about 90 AI steps across the restructure, the 5M2210 builds, the Fmax work and the shared power flow · about 210K new tokens, 20-25M processed · without AI: 1-2 weeks, most of it building and debugging the gate-level power flow.

## Late afternoon: more families

Next came rows for Cyclone IV E, Cyclone V and MAX 10, each with a smallest and a largest device:

| Family | Smallest | Largest |
| --- | --- | --- |
| Cyclone IV E | EP4CE10 | EP4CE115 |
| Cyclone V | 5CEFA4 | 5CEFA9 |
| MAX 10 | 10M02 | 10M50 |

The `multi_adder` builds scale from 285 adders in the 10M02 to 22,700 in the 5CEFA9. Getting there meant more method notes:

- Quartus Lite writes no SDF timing for MAX 10 and Cyclone V, so those builds use zero-delay simulation. On the EP4CE10, zero-delay and SDF simulation were shown to agree within 2%.
- The largest devices are simulated for 200 clocks instead of 1000, which changes the estimate by about 1%.

Those compiles and power runs were still in progress when this was written.

> **By the numbers:** about 110 AI steps so far, much of it waiting on compiles · about 170K new tokens, 15-30M processed · without AI: 3-5 days, dominated by the same compile time.

These devices also contain block RAM and DSP multipliers, which an adder chain leaves idle. The engineer noted that this "will be covered on a future prompt".

## Evening: the FIR

That prompt came at 16:46, while the second agent was still compiling. A third agent session was asked to create a new design in its own directory, touching nothing else: a configurable FIR filter able to use 80% of a device's DSP and RAM, scalable in multiplier width, taps and filters, aware that families have different RAM blocks (M9K or M20K), and ready for floating point later with FP32 and FP16 configurations.

To make a FIR tax a device the way the adder chain does, every multiplier and every RAM has to work on every clock. The design became a time-multiplexed, multichannel direct-form FIR:

- With `NUM_CHANNELS` interleaved channels, each tap's one-sample delay becomes a RAM about `NUM_CHANNELS` words deep.
- Each tap can have a coefficient RAM, with one coefficient per channel.
- A pipelined adder tree sums the products.
- Filters are cascaded, each one's input mixed with the previous output, so none can be optimized away.
- Coefficients are loaded at run time, so no multiplier can be reduced to shifts and adds.

Resources are chosen by parameter, per filter:

- `RAM_STYLE`: M9K, M10K (Cyclone V has neither M9K nor M20K), M20K, MLAB or registers.
- How many filters keep coefficients in registers rather than RAM. This tunes the RAM-to-multiplier ratio to each device.
- How many filters build their multipliers or memories from logic, to fill LUTs as well.

FP32 and FP16 use the same soft IEEE 754 multiplier and adder, parameterized by exponent width.

Quartus Lite taught three lessons, now recorded in [`fir/AGENTS.md`](fir/AGENTS.md):

- It rejects `localparam` in a parameter port list.
- It has no elaboration-time `$error`.
- Its `multstyle` attribute applies to every instance of a module whatever its parameters, so one filter asking for logic multipliers silently moved every filter's multipliers out of the DSP blocks. Separate `fir_mult_dsp` and `fir_mult_logic` modules fixed it.

The testbench models every filter in the cascade cycle by cycle, bit-exact for floating point, including the adder tree's summation order. To check that it could fail, the agent deliberately broke rounding, a delay pointer and the coefficient alignment, and it caught all three. Synthesis trials on Cyclone IV E, MAX 10 and Cyclone V put every bit of delay line and coefficient in block RAM and every multiplier where it was asked to go. At 17:08 the FIR was committed and pushed as "created fir project for taxing devices with mults and ram".

> **By the numbers:** 22 minutes (16:46-17:08), including simulation and synthesis runs · about 50 AI steps · about 180K new tokens, 6-8M processed · without AI: 2-3 weeks. The soft floating-point operators and the bit-exact testbench model alone are several days of careful work.

## Where it stands

By the end of the day the repository had:

- Three family-independent designs: `pulse_cnt`, `multi_adder` and `fir`.
- A shared Quartus flow that builds, checks timing and estimates power from gate-level simulation.
- Build directories for four families, eight devices and two designs per device.
- A results page that regenerates its own table and plot from a CSV.

Still to come:

- The Cyclone IV E, Cyclone V and MAX 10 figures in the results table.
- FIR builds sized to fill each device's DSP and RAM, starting with a shared `synth/fir.sdc`.
- Families with hard floating-point DSP, where the FIR's FP32 and FP16 configurations will matter.

## By the numbers

The `By the numbers` notes in each section use three measures:

- **Elapsed time** comes from commit times and session timestamps.
- **AI steps** are the number of times the model ran, each step reading the conversation so far and then writing a reply, editing a file or running a tool.
- **Tokens** are the chunks of text a language model reads and writes, about three quarters of a word each. *New* tokens are the text a task added: prompts, replies, code written and tool output read. *Processed* tokens count the whole conversation being re-read on every step, which is how model usage is usually measured; most of it is cached.

Token counts are estimated from the saved agent transcripts, scaled up about four times to cover the system prompt, tool definitions and tool output the transcripts leave out. Treat them as ±50%.

The "without AI" figures are rough estimates of how long an experienced FPGA engineer would take with the same tools and no AI. They are judgments, not measurements.

| | Whole day |
| --- | --- |
| Elapsed time | about 8 hours (09:04-17:20), with two agents working in parallel from 16:46 |
| AI steps | about 400 |
| New tokens | about 0.9 million, roughly 700,000 words: about seven novels |
| Processed tokens | about 50-70 million |
| Files written | about 70, not counting the imported Altera skills: RTL, testbenches, build scripts, 16 Quartus builds, documentation and plot scripts |
| Estimated effort without AI | about 4-6 weeks |

Most of the tokens went on reading tool output: Quartus compile reports, timing reports, power reports and simulation logs. The code itself is a small fraction. The FIR's twelve RTL files and two testbenches are about 20K tokens, against 180K for the whole task.

### For a non-FPGA audience

- **What was built.** An FPGA is a chip whose circuit is defined by the designer after manufacture. This project compares several generations of Altera FPGAs by filling each chip with simple arithmetic circuits and measuring how much energy each calculation costs.
- **Where the speedup comes from.** The engineer decided *what* to build and *why*: the unit of work, the fairness of the comparison, when a result looked wrong. The AI did the *how*. It wrote the hardware description, wrote tests that check it, ran the vendor tools, read their reports, and fixed problems, often across a dozen files at once.
- **What stayed human.** Every design decision in this story came from the engineer, and so did every question that caught a problem:
  - Is an 8-bit add a fair unit of work?
  - Has power really scaled with clock frequency?
  - Should these projects be reorganized to be reused across families?
- **What the AI checked for itself.** Before reporting the FIR as done, the agent deliberately broke the design three ways to prove its own tests would notice. It also found a tool behaviour, the multiplier-style attribute leaking between instances, that would have silently skewed the results.
