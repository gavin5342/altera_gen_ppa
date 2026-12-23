# pulse_cnt on the 5CEFA9U19C7: 64 15-bit channels, as on the 5CEFA4 (cs_n to miso misses the placeholder SPI I/O budget).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone5_proj/pulse_cnt_5cefa9

set device 5CEFA9U19C7
set parameters {WIDTH 15 NUM_CHANNELS 64}
