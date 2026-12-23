# pulse_cnt on the EP4CE10U14I7: 85 15-bit channels, limited by user I/O pins (172 of 180).
# Build settings only; the shared flow is in synth/ at the repository root.
# Build with: synth/build.sh cyclone4e_proj/pulse_cnt_ep4ce10

set device EP4CE10U14I7
set parameters {WIDTH 15 NUM_CHANNELS 85}
