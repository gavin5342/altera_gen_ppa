# pulse_cnt on the 5CEFA4M13C6: 64 15-bit channels, limited by timing of the placeholder SPI I/O budget.
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone5_proj/pulse_cnt_5cefa4

set device 5CEFA4M13C6
set parameters {WIDTH 15 NUM_CHANNELS 64}
