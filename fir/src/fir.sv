`default_nettype none

// Cascade of NUM_FILTERS multichannel FIR filters (fir_filter), used to fill
// a device's DSP blocks, block RAM and logic with multiplies, delay lines and
// adders that are all busy on every clock. See README.md.
//
// Filter 0 filters data_i. Filter f > 0 filters data_i XOR (the output of
// filter f-1 masked by MIX_MASK), so every filter feeds the last one, which
// drives data_o, and none are optimized away. For floating point only the
// fraction bits are mixed, so the input exponent range is that of data_i.
//
// Resource knobs, per filter:
//   multipliers: NUM_TAPS per filter; the first NUM_LOGIC_MULT_FILTERS
//                filters build them from logic, with LOGIC_MUL_LATENCY
//                stages, the rest from DSP blocks with MUL_LATENCY.
//   memory:      NUM_TAPS - 1 delay lines of NUM_CHANNELS - 1 words, plus
//                NUM_TAPS coefficient RAMs of NUM_CHANNELS words, except in
//                the first NUM_COEF_REG_FILTERS filters, which keep one
//                coefficient per tap in a register, shared by all channels.
//                The first NUM_LOGIC_RAM_FILTERS filters use LOGIC_RAM_STYLE,
//                the rest RAM_STYLE (see fir_ram).
//   logic:       the adder trees, plus any logic multipliers and memories.
//
// Pin knobs, for packages with few I/O:
//   COEF_LOAD_CLOCKS: every coefficient write field (filter, tap, channel and
//                value) is presented over this many clocks, most significant
//                chunk first, so each port is 1/COEF_LOAD_CLOCKS of its
//                field's width (rounded up). coef_we_i and coef_all_i go with
//                the last chunk.
//   OUT_WIDTH:   data_o is the last filter's output XOR-folded to this many
//                bits (0: full width), so every output bit still drives a pin.
module fir #(
    parameter      DATA_TYPE              = "INT",   // "INT", "FP32" or "FP16"
    parameter int  MULT_WIDTH             = 18,      // "INT" only
    parameter int  NUM_TAPS               = 8,
    parameter int  NUM_FILTERS            = 2,
    parameter int  NUM_CHANNELS           = 4,
    parameter int  NUM_COEF_REG_FILTERS   = 0,
    parameter      RAM_STYLE              = "AUTO",
    parameter int  NUM_LOGIC_RAM_FILTERS  = 0,
    parameter      LOGIC_RAM_STYLE        = "logic",
    parameter int  NUM_LOGIC_MULT_FILTERS = 0,
    parameter int  MUL_LATENCY            = (DATA_TYPE == "INT") ? 2 : 3,
    parameter int  ADD_LATENCY            = (DATA_TYPE == "INT") ? 1 : 3,
    parameter int  LOGIC_MUL_LATENCY      = MUL_LATENCY,     // logic multipliers
    parameter int  COEF_LOAD_CLOCKS       = 1,
    parameter int  OUT_WIDTH              = 0,
    // Derived (Quartus Lite has no localparam here); leave at the default.
    parameter  int WIDTH     = (DATA_TYPE == "FP32") ? 32 : (DATA_TYPE == "FP16") ? 16 : MULT_WIDTH,
    parameter  int FILTER_AW = (NUM_FILTERS > 1) ? $clog2(NUM_FILTERS) : 1,
    parameter  int TAP_AW    = (NUM_TAPS > 1) ? $clog2(NUM_TAPS) : 1,
    parameter  int CHAN_AW   = (NUM_CHANNELS > 1) ? $clog2(NUM_CHANNELS) : 1,
    parameter  int FILTER_PW = (FILTER_AW + COEF_LOAD_CLOCKS - 1) / COEF_LOAD_CLOCKS,
    parameter  int TAP_PW    = (TAP_AW + COEF_LOAD_CLOCKS - 1) / COEF_LOAD_CLOCKS,
    parameter  int CHAN_PW   = (CHAN_AW + COEF_LOAD_CLOCKS - 1) / COEF_LOAD_CLOCKS,
    parameter  int COEF_PW   = (WIDTH + COEF_LOAD_CLOCKS - 1) / COEF_LOAD_CLOCKS,
    parameter  int OUT_W     = (OUT_WIDTH > 0) ? OUT_WIDTH : WIDTH
) (
    input  wire logic                 sys_clk,
    input  wire logic                 sys_rst,
    input  wire logic [WIDTH-1:0]     data_i,
    input  wire logic                 coef_we_i,
    input  wire logic                 coef_all_i,    // write every filter and tap
    input  wire logic [FILTER_PW-1:0] coef_filter_i,
    input  wire logic [TAP_PW-1:0]    coef_tap_i,
    input  wire logic [CHAN_PW-1:0]   coef_chan_i,
    input  wire logic [COEF_PW-1:0]   coef_i,
    output logic      [OUT_W-1:0]     data_o
);

    localparam int FP_MAN_W = (DATA_TYPE == "FP16") ? 10 : 23;
    localparam logic [WIDTH-1:0] MIX_MASK =
        (DATA_TYPE == "INT") ? '1 : WIDTH'((64'd1 << FP_MAN_W) - 64'd1);

    // These registers feed every filter; maxfan lets Quartus duplicate them
    // next to their loads.
    (* maxfan = 16 *) logic [WIDTH-1:0]     data_q;
    (* maxfan = 16 *) logic                 cw_we_q, cw_all_q;
    (* maxfan = 16 *) logic [FILTER_AW-1:0] cw_filter_q;
    (* maxfan = 16 *) logic [TAP_AW-1:0]    cw_tap_q;
    (* maxfan = 16 *) logic [CHAN_AW-1:0]   cw_chan_q;
    (* maxfan = 16 *) logic [WIDTH-1:0]     cw_data_q;

    always_ff @(posedge sys_clk) begin
        data_q <= data_i;
    end

    always_ff @(posedge sys_clk or posedge sys_rst) begin
        if (sys_rst) cw_we_q <= 1'b0;
        else         cw_we_q <= coef_we_i;
    end

    logic [FILTER_AW-1:0] cmd_filter;
    logic [TAP_AW-1:0]    cmd_tap;
    logic [CHAN_AW-1:0]   cmd_chan;
    logic [WIDTH-1:0]     cmd_data;

    fir_deser #(.FIELD_W(FILTER_AW), .NUM_CLOCKS(COEF_LOAD_CLOCKS)) u_deser_filter (
        .sys_clk (sys_clk), .in_i (coef_filter_i), .field_o (cmd_filter));
    fir_deser #(.FIELD_W(TAP_AW), .NUM_CLOCKS(COEF_LOAD_CLOCKS)) u_deser_tap (
        .sys_clk (sys_clk), .in_i (coef_tap_i), .field_o (cmd_tap));
    fir_deser #(.FIELD_W(CHAN_AW), .NUM_CLOCKS(COEF_LOAD_CLOCKS)) u_deser_chan (
        .sys_clk (sys_clk), .in_i (coef_chan_i), .field_o (cmd_chan));
    fir_deser #(.FIELD_W(WIDTH), .NUM_CLOCKS(COEF_LOAD_CLOCKS)) u_deser_data (
        .sys_clk (sys_clk), .in_i (coef_i), .field_o (cmd_data));

    always_ff @(posedge sys_clk) begin
        cw_all_q    <= coef_all_i;
        cw_filter_q <= cmd_filter;
        cw_tap_q    <= cmd_tap;
        cw_chan_q   <= cmd_chan;
        cw_data_q   <= cmd_data;
    end

    logic [WIDTH-1:0] y [0:NUM_FILTERS-1];

    genvar f;
    generate
        for (f = 0; f < NUM_FILTERS; f++) begin : g_filter
            localparam LOGIC_RAM  = (f < NUM_LOGIC_RAM_FILTERS);
            localparam LOGIC_MULT = (f < NUM_LOGIC_MULT_FILTERS);
            localparam COEF_REG   = (f < NUM_COEF_REG_FILTERS);

            logic [WIDTH-1:0] x;
            logic             we;

            if (f == 0) begin : g_first
                assign x = data_q;
            end else begin : g_chain
                assign x = data_q ^ (y[f-1] & MIX_MASK);
            end
            assign we = cw_we_q && (cw_all_q || cw_filter_q == FILTER_AW'(f));

            fir_filter #(
                .DATA_TYPE        (DATA_TYPE),
                .WIDTH            (WIDTH),
                .NUM_TAPS         (NUM_TAPS),
                .NUM_CHANNELS     (NUM_CHANNELS),
                .COEF_PER_CHANNEL (!COEF_REG),
                .RAM_STYLE        (LOGIC_RAM ? LOGIC_RAM_STYLE : RAM_STYLE),
                .MULT_STYLE       (LOGIC_MULT ? "logic" : "dsp"),
                .MUL_LATENCY      (LOGIC_MULT ? LOGIC_MUL_LATENCY : MUL_LATENCY),
                .ADD_LATENCY      (ADD_LATENCY)
            ) u_filter (
                .sys_clk     (sys_clk),
                .sys_rst     (sys_rst),
                .x_i         (x),
                .coef_we_i   (we),
                .coef_all_i  (cw_all_q),
                .coef_tap_i  (cw_tap_q),
                .coef_chan_i (cw_chan_q),
                .coef_i      (cw_data_q),
                .y_o         (y[f])
            );
        end
    endgenerate

    always_comb begin
        data_o = '0;
        for (int i = 0; i < WIDTH; i++)
            data_o[i % OUT_W] = data_o[i % OUT_W] ^ y[NUM_FILTERS-1][i];
    end

endmodule

`default_nettype wire
