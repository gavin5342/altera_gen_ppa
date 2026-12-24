# Creation

How `altera_gen_ppa` came to be, over a day and a night: from 09:04 on Wednesday 23 December 2026 to the morning of Thursday 24 December. One engineer, six AI agent sessions, one 16-core PC, and a question: across the generations of Altera FPGA families, how much work does each one do, and at what cost in power?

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

The second agent session, which was still running the next morning, started with presentation. Should results be a GitHub Pages site? No: a Markdown file that GitHub renders is simpler, so results live in [`docs/results.md`](docs/results.md). Plots come from Python and matplotlib, always saved as a light and a dark SVG, and embedded with a `<picture>` element so GitHub shows the one matching the reader's theme. That became a rule in `AGENTS.md`, later tightened so that unchanged data gives byte-identical SVGs.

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

Those compiles and gate-level power runs went on into the evening. The 5CEFA9 alone took about 1.5 hours to compile and simulate.

> **By the numbers:** about 110 AI steps, much of it waiting on compiles · about 170K new tokens, 15-30M processed · without AI: 3-5 days, dominated by the same compile time.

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

## Evening: telling the story

At 17:18 the third session was asked to start this document, then to estimate the tokens behind each task and add the "By the numbers" notes. The engineer also wanted a talk for people outside FPGA work about the speedup AI gives. After weighing PowerPoint against a web deck, which had looked messy last time, they chose a Marp deck: slides in plain Markdown, with all styling in one theme file. It went to its own repository, [gavin5342/ai_create_story](https://github.com/gavin5342/ai_create_story), rather than a submodule, and has been published on [GitHub Pages](https://gavin5342.github.io/ai_create_story/) since 19:27.

> **By the numbers:** about 2 hours (17:18-19:27) · about 35 AI steps · about 75K new tokens · without AI: 1-2 days for the story and a 19-slide deck with a publishing pipeline.

## Evening: testing the method

With eight `multi_adder` builds finished, the engineer turned to whether the numbers could be trusted.

- **Vectorless or simulated power?** At 18:46 the agent compared the two on all eight builds. With the input toggle rate set to 50%, which is what random data gives, vectorless estimation came within 3.6% of the gate-level simulation. The Quartus default of 12.5% was 19-62% low. Vectorless became the default, and after midnight the only method allowed: it needs no simulator, and takes minutes where simulation took up to 90 on the largest device. The engineer also insisted the comparison be made at the same clocks as the results, not at whatever clocks the old runs had used.
- **A misleading Fmax.** "The 79 MHz for 5CEFA9 is misleading." It came from a fit constrained to 50 MHz, and the Fitter stops trying once the constraint is met. Fitting every build for speed moved the 5CEFA9 to 257 MHz and the 5CEFA4 from 152 to 334 MHz. A half-size trial showed that utilization was not what held the 5CEFA9 back; it is a slower speed grade. "Fit for speed, never report Fmax from a 50 MHz fit" became a rule in `AGENTS.md`.
- **A pin, not the logic.** Cyclone IV E and MAX 10 then stopped at 250 MHz, the toggle-rate limit of a 3.3-V LVCMOS clock pin. The engineer asked for LVDS clocks where a family has them, and the adders reached 312-341 MHz. The agent flagged one cost: on the 10M02's 36-ball package, the LVDS clock pulls a shared bank supply down to 2.5 V with 3.3-V inputs still on it, something a real board would have to allow for.

At 22:30 the day's work was committed as "selected parts for 65-28nm and built projects, adder only", and the report tables were given SI prefixes so every number stays between 0.01 and 1000.

> **By the numbers:** about 4 hours (18:46-22:41) · about 110 AI steps · about 200K new tokens · without AI: about a week, most of it re-running fits and power at new settings.

## Night: the FIR meets real devices

At 22:44 the second session was asked to build the FIR on all six Cyclone IV E, Cyclone V and MAX 10 devices, aiming for 80% use of multipliers, RAM and logic. The results, in operations per second (one multiply or one add):

| Family | FIR Fmax | OPS at Fmax | Energy per operation |
| --- | --- | --- | --- |
| Cyclone IV E | 206-227 MHz | 25-253 GOPS | 15.6-18.7 pJ |
| MAX 10 | 234-256 MHz | 11-133 GOPS | 15.8-17.4 pJ |
| Cyclone V | 217-279 MHz | 134-580 GOPS | 11.0-12.5 pJ |

Real devices changed the RTL. The 10M02 has only 19 usable pins, so coefficients load one bit per port per clock and the output is folded onto two pins. The Fitter had packed each filter's delay RAMs into two blocks because they shared address counters, so each tap got its own. Logic multipliers gained pipeline stages, because at 150-210 MHz they had set the Fmax. On Cyclone V a DSP block turned out to hold two INT8 multipliers and an adder, not three 9×9 multipliers, and the sizing was redone on that basis.

This was also the night the sessions started to get in each other's way. When this agent stopped its own builds with `pkill -f quartus_`, it also killed another session's Quartus Pro power runs, which had to be run again. Another session's commit picked up its half-finished scripts. From then on, agents checked the running processes and named the files they staged.

> **By the numbers:** about 3.5 hours (22:44-02:11) · about 115 AI steps · about 200K new tokens · without AI: 1-2 weeks, for the RTL timing fixes and six device-sized builds.

## Night: two more families, a newer Quartus

At 23:52, in a fourth session, the engineer asked whether the Quartus Prime Pro 26.3 install supported Cyclone 10 GX and Agilex 3. It did, so a `setup_env_pro.sh` was added beside the Lite environment, and the two families were added to the rules and the report. The agent corrected the part list on the way:

- `A3CW065BM12AE6S` does not exist. The 065 die is sold only without the processor system, so the build uses `A3CY065BM12AE6S`.
- `10CX220YU19E6G` is an ordering code. Quartus calls the same part `10CX220YU484E6G`.

The engineer set the I/O rules: 1.8 V pins on both families, and an LVDS clock where the pin limits Fmax, which on Agilex 3 means its 1.3 V True Differential Signaling standard. On Agilex 3 a device-wide 1.8 V default was not enough; the Fitter could place no pin until the standard was also set on every pin. The Cyclone 10 GX held 15,900 8-bit adders and reached 309 MHz. Agilex 3 reached 415 MHz, capped by the minimum register period of its speed grade rather than by the clock pin.

Because these families are built with Quartus Pro, the engineer then allowed every `quartus-mcp` tool in their directories, not only the documentation search. `synth/build.sh` stays the flow of record, because an MCP compile skips the build's checks and power runs.

> **By the numbers:** about 8.5 hours (23:52-08:29), mostly compile time · about 170 AI steps · about 250K new tokens · without AI: about a week, including learning a second Quartus edition's I/O standards.

## Night: what is a practical clock?

Half an hour before the Pro work began, a fifth session started with a simple question, typed in capitals: what Fmax did each `pulse_cnt` build reach? (Caps Lock was stuck in the NoMachine remote desktop client. The agent checked the server's keyboard state and found the fault was on the client side.) The answer was 51-56 MHz, because the builds had been fitted for 50 MHz and the SPI pins set their timing. With I/O made a false path ("we can consider IO timing a separate task") and each build fitted for speed, `pulse_cnt` reached 106-368 MHz on the Lite families and 415-636 MHz on the Pro ones.

That gave the project a better idea of a practical clock than the fixed 50 MHz: a clock at which a real control design runs. The definition changed three times, each at the engineer's request:

1. The `pulse_cnt` Fmax of the same device.
2. The lower of that and the adder Fmax, after the agent pointed out that on three devices `pulse_cnt` was faster than the adders, so power was being estimated at a clock the adders could not meet.
3. The lower of the `pulse_cnt` Fmax and the fastest Nios V processor core, whose Fmax the agent read from Altera's published benchmarks through `quartus-mcp`. Agilex 3 has no published figure, so the engineer set it at 0.8 × the Agilex 5 figures.

In the same session, the vectorless-only power rule went into every `AGENTS.md`.

> **By the numbers:** the `pulse_cnt` session ran 23:25-08:38 with about 120 AI steps and about 160K new tokens; the practical-clock and Nios V work in the second session added about 60 steps · without AI: 3-4 days.

## Early morning: pipelining that didn't pay

At 02:33 the engineer asked for Hyperflex-style pipelining on Cyclone V, Cyclone 10 GX and Agilex 3, "if it helps". A register after every second adder raised Fmax by 8-13%, but energy per add got 18-25% worse, because the extra registers toggle on every clock while the number of adds per clock stays the same. On a report that measures energy per operation, that is a loss. The builds went back to no pipelining, with the option (`PIPE_INTERVAL`) kept in the RTL but switched off, and the report says what was tried and why it was dropped.

> **By the numbers:** about 160 AI steps, the engineer's prompts pausing between 02:33 and 08:25 · about 250K new tokens · without AI: 2-3 days of trial fits.

## Morning: tidying up

From 08:25 the three overnight threads were committed one after another. Before committing "compile all devices to derive estimates", the agent found 14 builds whose reports were older than their RTL and rebuilt them all. The results table was sorted by process node instead of year, logic counts shown as 301K rather than 301000, and the energy plot given a logarithmic axis, so 0.5 pJ on Agilex 3 and 88 pJ on MAX V can share one chart. "Tidy up results" was pushed at 10:18.

The engineer then split total power into four clock points for each design: 50 MHz, 100 MHz, the practical clock and Fmax. When this was written, a sixth session was building the FIR on Cyclone 10 GX and Agilex 3, and the second was re-running power on every Lite build at the new clock points.

> **By the numbers:** about 2.5 hours (08:25-10:48) · about 150 AI steps · about 200K new tokens · without AI: 1-2 days.

## The bottleneck: one 16-core PC

From the late afternoon of the first day, the engineer's 16-core PC ran at 100% for much of the time, on `quartus_fit` and `quartus_pow`. Up to three agents were each launching Quartus jobs, usually four at a time, and the Fitter uses several cores per job. Some of the costs:

- A full compile and gate-level power run of the 5CEFA9 took about 1.5 hours, or about 47 minutes per build with three running at once.
- Each method change (fitting for speed, LVDS clocks, a new practical clock, four power clock points) meant re-running fits or power on every build.
- When this was written, two Quartus Pro FIR fits and four `quartus_pow` runs were running together, with a load average of 24 on 16 cores.

The agents learned to work around it. They checked the core count and free memory before launching builds, sized batches to fit in memory (a 5CEFA9 fit needs about 5.4 GB), and ran the largest builds first. Where the first day was limited by how fast the engineer could decide, the night was limited by how fast one PC could fit and analyse designs. The AI removed most of the engineering time; the tool time is still there.

## Where it stands

On the morning of 24 December the repository has:

- Three family-independent designs: `pulse_cnt`, `multi_adder` and `fir`.
- Six families, from MAX V (180 nm, 2010) to Agilex 3 (10 nm-class, 2024), on eleven devices and 28 Quartus builds, across two Quartus editions.
- A shared Quartus flow that fits for speed, checks timing, and estimates vectorless power at the practical clock and at Fmax.
- A results page with the families table, adder and FIR power tables, and log-scale energy plots, all regenerated from one CSV.

The headline so far: an 8-bit add costs about 88 pJ on the smallest MAX V and about 0.6 pJ on Agilex 3, roughly 150 times less, at the practical clock.

Still to come:

- The FIR on Cyclone 10 GX and Agilex 3, and the 50 MHz and 100 MHz power points, running as this was written.
- Families with hard floating-point DSP, where the FIR's FP32 and FP16 configurations will matter.
- I/O timing, set aside as a separate task.

## By the numbers

The `By the numbers` notes in each section use three measures:

- **Elapsed time** comes from commit times and session timestamps.
- **AI steps** are the number of times the model ran, each step reading the conversation so far and then writing a reply, editing a file or running a tool.
- **Tokens** are the chunks of text a language model reads and writes, about three quarters of a word each. *New* tokens are the text a task added: prompts, replies, code written and tool output read. *Processed* tokens count the whole conversation being re-read on every step, which is how model usage is usually measured; most of it is cached.

Token counts are estimated from the saved agent transcripts, scaled up about four times to cover the system prompt, tool definitions and tool output the transcripts leave out. Treat them as ±50%.

The "without AI" figures are rough estimates of how long an experienced FPGA engineer would take with the same tools and no AI. They are judgments, not measurements.

| | First day, to 17:20 | Evening to morning | Total |
| --- | --- | --- | --- |
| Elapsed time | about 8 hours (09:04-17:20), two agents in parallel from 16:46 | about 17.5 hours (17:18 on 23 December to 10:48 on 24 December), up to three agents in parallel | about 26 hours |
| AI steps | about 400 | about 900 | about 1,300 |
| New tokens | about 0.9 million | about 1.3 million | about 2.2 million, roughly 1.7 million words: about 17 novels |
| Processed tokens | about 50-70 million | about 100-150 million | about 150-220 million |
| Files written | about 70, not counting the imported Altera skills | about 90 touched, 30 of them new, including 12 more Quartus builds | about 100 new files, many edited again overnight |
| Estimated effort without AI | about 4-6 weeks | about 4-6 weeks | about 2-3 months |

Most of the tokens went on reading tool output: Quartus compile reports, timing reports, power reports and simulation logs. The code itself is a small fraction. The FIR's twelve RTL files and two testbenches are about 20K tokens, against 180K for the whole task.

The "without AI" estimates cover engineering time only. The compile and power runs would take as long by hand, and an engineer working alone would probably run fewer of them.

### For a non-FPGA audience

- **What was built.** An FPGA is a chip whose circuit is defined by the designer after manufacture. This project compares several generations of Altera FPGAs by filling each chip with simple arithmetic circuits and measuring how much energy each calculation costs.
- **Where the speedup comes from.** The engineer decided *what* to build and *why*: the unit of work, the fairness of the comparison, when a result looked wrong. The AI did the *how*. It wrote the hardware description, wrote tests that check it, ran the vendor tools, read their reports, and fixed problems, often across a dozen files at once.
- **What stayed human.** Every design decision in this story came from the engineer, and so did every question that caught a problem:
  - Is an 8-bit add a fair unit of work?
  - Has power really scaled with clock frequency?
  - Should these projects be reorganized to be reused across families?
  - Isn't that 79 MHz misleading?
  - What clock would a real design actually run at?
  - Is a faster design worth it if each calculation costs more energy?
- **What the AI checked for itself.** Before reporting the FIR as done, the agent deliberately broke the design three ways to prove its own tests would notice. It also found a tool behaviour, the multiplier-style attribute leaking between instances, that would have silently skewed the results. Overnight it caught a part number that does not exist, a power estimate made at a clock the design could not reach, and a board-level voltage conflict that the vendor tool accepted without complaint.
- **What AI does not speed up.** The vendor tools still take as long as they take. For much of the night a 16-core PC ran flat out fitting and analysing designs, and that, not the engineer, set the pace.
