# pulse_cnt on the EP4CE115F23C7: 135 15-bit channels, limited by user I/O pins (272 of 281).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone4e_proj/pulse_cnt_ep4ce115

set device EP4CE115F23C7
set parameters {WIDTH 15 NUM_CHANNELS 135}
