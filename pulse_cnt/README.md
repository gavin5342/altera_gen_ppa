# PULSE CNT
This project is a pulse width counter. It is family-independent: the RTL, testbench and simulation live here, and each FPGA family has its own Quartus build (see [Builds](#builds)).

## Parameters

| Parameter | Default | Description |
| --- | --- | --- |
| `WIDTH` | 15 | Width of the counter, the storage register and an SPI transaction |
| `NUM_CHANNELS` | 1 | Number of independent pulse counter channels |

The testbench is run for `WIDTH` = 8 and 15 with one channel, and `WIDTH` = 15 with 3 channels.

## Channels
Each channel is a complete pulse width counter with its own `pulse_in[c]` and `miso[c]`. All channels share `sys_clk` and `cs_n`, so one SPI transaction reads every channel in parallel, one bit per clock on each `miso[c]`. Everything below describes one channel.

## Clock and reset
 - `sys_clk` is a free-running oscillator of period T; 1 count = T. Each build runs it at 0.8 × the build's practical Fmax (see [Builds](#builds)); the times below are for T = 20 ns (50 MHz) and scale with T.
 - There is no reset pin. The design relies on the device's power-up register states. A `pulse_in` rising edge restarts the counter and `cs_n` going low reloads the SPI shift register, so normal operation brings all state to a known value.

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
 - Because `pulse_in` is asynchronous, a pulse of width W may give N = floor(W / T) or ceil(W / T), so a reading can vary by 1 count from pulse to pulse.
 - A pulse shorter than one clock period T may be missed entirely; if it is sampled on one edge it reads 0.
 - The low time between pulses must also span at least one rising edge of `sys_clk`, or two pulses merge into one.
 - Readings: 0 = 1 cycle, up to 2^`WIDTH`-1 = 2^`WIDTH` cycles or longer:
   - `WIDTH` = 15: 32766 = 32767 cycles (655.34 us), 32767 = 32768 cycles (655.36 us) or longer.
   - `WIDTH` = 8: 254 = 255 cycles (5.1 us), 255 = 256 cycles (5.12 us) or longer.
 - The readback value is undefined until the first pulse has been received (for example after power-up). There is no valid or stale flag.

## SPI interface
 - Read-only: the only operation is reading the `WIDTH`-bit storage register. There is no MOSI and no command byte.
 - SPI clock is the system clock `sys_clk`; there is no separate SCLK pin and no clock-domain crossing.
 - `sys_clk` is shared with the SPI master. Because the clock never stops, a transaction is framed by `cs_n` alone: the master asserts `cs_n` and samples `miso` on the next `WIDTH` rising edges of `sys_clk`.
 - SPI mode 0 (CPOL=0, CPHA=0) compatible: the master samples `miso` on the rising edge of `sys_clk`. To save logic and setup margin, the design changes `miso` one clock-to-out after each rising edge rather than on the falling edge, so the master's hold time must be shorter than the device's minimum clock-to-out.
 - The MSB is on `miso` as soon as `cs_n` goes low, before the first sampling edge.
 - MSB first, `WIDTH` bits per transaction.
 - `cs_n` is active low and synchronous to `sys_clk` (it is not passed through a synchronizer).
 - There is no separate shift register. While `cs_n` is low, the storage register rotates left by one bit per clock, and `miso` presents its MSB. After `WIDTH` clocks it is back to its original value, so a repeated read returns the same value.
 - Captures are blocked while `cs_n` is low: a pulse whose falling edge occurs during a read is not stored.
 - The master must hold `cs_n` low for exactly `WIDTH` clocks (or a multiple of `WIDTH`). Any other length leaves the storage register rotated, and later reads return a scrambled value until the next capture.
 - `miso` is tri-stated while `cs_n` is high.

## Simulate
`sim/run.sh` compiles `src/` and `tb/` in Questa from `sim/gen/`, runs the testbench for `WIDTH` = 8 and 15 with one channel and for `WIDTH` = 15 with 3 channels, and passes if every run prints `TEST PASSED`. With several channels, channel c gets a pulse one cycle longer than channel c-1, so a crossed or shared channel reads the wrong value. It needs `QUESTA_ROOTDIR` and `SALT_LICENSE_SERVER`; see [Tool setup](../README.md#tool-setup) in the root README.

## Builds

Each build's `sys_clk` is 0.8 × its practical Fmax, the restricted Fmax at the slowest corner of a trial fit made for speed (see the build's `synth/build.tcl`).

| Family | Device | Parameters | Practical Fmax | `sys_clk` | Build |
| --- | --- | --- | --- | --- | --- |
| MAX V | 5M40ZM64C4N | `WIDTH` = 15, `NUM_CHANNELS` = 1 | 105.9 MHz | 84 MHz | [`maxv_proj/pulse_cnt_5m40`](../maxv_proj/pulse_cnt_5m40/) |
| MAX V | 5M2210ZF256C4N | `WIDTH` = 15, `NUM_CHANNELS` = 50 | 148.6 MHz | 118 MHz | [`maxv_proj/pulse_cnt_5m2210`](../maxv_proj/pulse_cnt_5m2210/) |
| Cyclone IV E | EP4CE10U14I7 | `WIDTH` = 15, `NUM_CHANNELS` = 85 | 250.0 MHz (I/O limit) | 200 MHz | [`cyclone4e_proj/pulse_cnt_ep4ce10`](../cyclone4e_proj/pulse_cnt_ep4ce10/) |
| Cyclone IV E | EP4CE115F23C7 | `WIDTH` = 15, `NUM_CHANNELS` = 135 | 271.3 MHz | 217 MHz | [`cyclone4e_proj/pulse_cnt_ep4ce115`](../cyclone4e_proj/pulse_cnt_ep4ce115/) |
| Cyclone V | 5CEFA4M13C6 | `WIDTH` = 15, `NUM_CHANNELS` = 64 | 367.7 MHz | 294 MHz | [`cyclone5_proj/pulse_cnt_5cefa4`](../cyclone5_proj/pulse_cnt_5cefa4/) |
| Cyclone V | 5CEFA9U19C7 | `WIDTH` = 15, `NUM_CHANNELS` = 64 | 332.1 MHz | 265 MHz | [`cyclone5_proj/pulse_cnt_5cefa9`](../cyclone5_proj/pulse_cnt_5cefa9/) |
| MAX 10 | 10M02DCV36C7G | `WIDTH` = 15, `NUM_CHANNELS` = 8 | 298.3 MHz | 238 MHz | [`max10_proj/pulse_cnt_10m02`](../max10_proj/pulse_cnt_10m02/) |
| MAX 10 | 10M50DAF256I6G | `WIDTH` = 15, `NUM_CHANNELS` = 83 | 325.6 MHz | 260 MHz | [`max10_proj/pulse_cnt_10m50`](../max10_proj/pulse_cnt_10m50/) |
| Cyclone 10 GX | 10CX220YU484E6G | `WIDTH` = 15, `NUM_CHANNELS` = 92 | 636.1 MHz | 508 MHz | [`cyclone10gx_proj/pulse_cnt_10cx220`](../cyclone10gx_proj/pulse_cnt_10cx220/) |
| Agilex 3 | A3CY065BM12AE6S | `WIDTH` = 15, `NUM_CHANNELS` = 79 | 414.9 MHz (device limit) | 331 MHz | [`agilex3_proj/pulse_cnt_a3cy065`](../agilex3_proj/pulse_cnt_a3cy065/) |
| Agilex 3 | A3CW135BM16AE6S | `WIDTH` = 15, `NUM_CHANNELS` = 19 | 414.9 MHz (device limit) | 331 MHz | [`agilex3_proj/pulse_cnt_a3cw135`](../agilex3_proj/pulse_cnt_a3cw135/) |
| Agilex 5E group B | A5EA007BB15AE4S | `WIDTH` = 15, `NUM_CHANNELS` = 39 | 569.5 MHz | 473 MHz | [`agilex5_proj/pulse_cnt_a5ea007`](../agilex5_proj/pulse_cnt_a5ea007/) |
| Agilex 5E group B | A5EC013BM16AE4S | `WIDTH` = 15, `NUM_CHANNELS` = 19 | 573.7 MHz | 495 MHz | [`agilex5_proj/pulse_cnt_a5ec013`](../agilex5_proj/pulse_cnt_a5ec013/) |
| Agilex 5E group A | A5EC065AB23AE1V | `WIDTH` = 15, `NUM_CHANNELS` = 59 | 693.5 MHz (device limit) | 552 MHz | [`agilex5_proj/pulse_cnt_a5ec065`](../agilex5_proj/pulse_cnt_a5ec065/) |

## Ports

| Port | Direction | Description |
| --- | --- | --- |
| `sys_clk` | input | System clock (frequency set per build), also the SPI clock |
| `pulse_in[NUM_CHANNELS-1:0]` | input | Asynchronous pulse to measure, one per channel |
| `cs_n` | input | SPI chip select, active low, shared by all channels |
| `miso[NUM_CHANNELS-1:0]` | output (tri-state) | SPI data out, one per channel |
