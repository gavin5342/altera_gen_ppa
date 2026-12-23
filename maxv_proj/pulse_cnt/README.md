# PULSE CNT
This project is a pulse width counter project to implement in MAX V.

## Target device
5M40ZM64C4N

## Parameters

| Parameter | Default | Description |
| --- | --- | --- |
| `WIDTH` | 15 | Width of the counter, the storage register and an SPI transaction |

The testbench is run for `WIDTH` = 8 and 15.

## Clock and reset
 - `sys_clk` is a 50 MHz free-running oscillator (20 ns period, 1 count = 20 ns).
 - There is no reset pin. The design relies on MAX V power-up register states. A `pulse_in` rising edge restarts the counter and `cs_n` going low reloads the SPI shift register, so normal operation brings all state to a known value.

## Operation
Reset counter on pulse_in rising edge.
Capture counter on pulse_in falling edge and transfer to storage register.
storage register may be read using SPI interface.
Counter and storage registers are `WIDTH` bits.
pulse_in is double-registered for metastability

### Measured value
 - The pulse is the high time of `pulse_in`.
 - N is the number of consecutive `sys_clk` rising edges at which the synchronized `pulse_in` is high.
 - The stored reading is N-1, saturating at 2^`WIDTH`-1 (32767 for the default `WIDTH` = 15, 255 for `WIDTH` = 8). It does not wrap.
 - Because `pulse_in` is asynchronous, a pulse of width W may give N = floor(W / 20 ns) or ceil(W / 20 ns), so a reading can vary by 1 count from pulse to pulse.
 - A pulse shorter than one clock period (20 ns) may be missed entirely; if it is sampled on one edge it reads 0.
 - The low time between pulses must also span at least one rising edge of `sys_clk`, or two pulses merge into one.
 - Readings: 0 = 1 cycle, up to 2^`WIDTH`-1 = 2^`WIDTH` cycles or longer:
   - `WIDTH` = 15: 32766 = 32767 cycles (655.34 us), 32767 = 32768 cycles (655.36 us) or longer.
   - `WIDTH` = 8: 254 = 255 cycles (5.1 us), 255 = 256 cycles (5.12 us) or longer.
 - The readback value is undefined until the first pulse has been received (for example after power-up). There is no valid or stale flag.

## SPI interface
 - Read-only: the only operation is reading the `WIDTH`-bit storage register. There is no MOSI and no command byte.
 - SPI clock is the system clock `sys_clk`; there is no separate SCLK pin and no clock-domain crossing.
 - `sys_clk` is shared with the SPI master. Because the clock never stops, a transaction is framed by `cs_n` alone: the master asserts `cs_n` and samples `miso` on the next `WIDTH` rising edges of `sys_clk`.
 - SPI mode 0 (CPOL=0, CPHA=0) compatible: the master samples `miso` on the rising edge of `sys_clk`. To save logic and setup margin, the design changes `miso` one clock-to-out after each rising edge rather than on the falling edge, so the master's hold time must be shorter than the MAX V minimum clock-to-out.
 - The MSB is on `miso` as soon as `cs_n` goes low, before the first sampling edge.
 - MSB first, `WIDTH` bits per transaction.
 - `cs_n` is active low and synchronous to `sys_clk` (it is not passed through a synchronizer).
 - There is no separate shift register. While `cs_n` is low, the storage register rotates left by one bit per clock, and `miso` presents its MSB. After `WIDTH` clocks it is back to its original value, so a repeated read returns the same value.
 - Captures are blocked while `cs_n` is low: a pulse whose falling edge occurs during a read is not stored.
 - The master must hold `cs_n` low for exactly `WIDTH` clocks (or a multiple of `WIDTH`). Any other length leaves the storage register rotated, and later reads return a scrambled value until the next capture.
 - `miso` is tri-stated while `cs_n` is high.

## Build and simulate
Before running the scripts, set these environment variables for your machine:

| Variable | Used by | Example |
| --- | --- | --- |
| `QUARTUS_ROOTDIR` | `synth/build.sh` | `/opt/altera/qlite_25_1/quartus` |
| `QUESTA_ROOTDIR` | `sim/run.sh` | `/opt/altera/qpro/questa_fe` |
| `SALT_LICENSE_SERVER` | `sim/run.sh` (Questa license) | `1717@licserver` |

Questa 2025.2 reads its license from `SALT_LICENSE_SERVER`; setting only `LM_LICENSE_FILE` is not enough. Quartus Prime Lite needs no license.

The scripts run the tools from `$QUARTUS_ROOTDIR/bin` and `$QUESTA_ROOTDIR/bin` rather than whatever is first on `PATH`, and stop with an error if a variable is missing. A convenient way to set them is a `setup_env.sh` at the repository root that exports them, run with `source setup_env.sh`. That file is machine-specific and ignored by git.

 - Simulate: `sim/run.sh`. It compiles `src/` and `tb/` in Questa from `sim/gen/` runs the testbench for `WIDTH` = 8 and 15, and passes if both runs print `TEST PASSED`.
 - Build: `synth/build.sh`. It creates the Quartus project in `synth/gen/` from `synth/create_project.tcl`, runs a full compile, timing analysis and the Power Analyzer (typical device, Tj = 70 °C, default 12.5% input toggle rate; report in `synth/gen/output_files/pulse_cnt.pow.summary`), and fails if any SDC constraint did not bind, any path is unconstrained, or any slack is negative. The programming file is `synth/gen/output_files/pulse_cnt.pof`.

Everything under `gen/` is generated and not tracked. `synth/create_project.tcl` is the tracked source for the `.qsf`; back-annotated pin locations go there.

The SPI input/output delays in `synth/pulse_cnt.sdc` are placeholders (5 ns master clock-to-out, 5 ns setup, 0 ns hold) until an SPI master is chosen.

## Pins
All pins use the 3.3-V LVCMOS I/O standard. Pin locations are not assigned yet: Quartus picks them, and they will be back-annotated into the `.qsf` later.

| Pin | Direction | Description |
| --- | --- | --- |
| `sys_clk` | input | 50 MHz system clock, also the SPI clock |
| `pulse_in` | input | Asynchronous pulse to measure |
| `cs_n` | input | SPI chip select, active low |
| `miso` | output (tri-state) | SPI data out |
