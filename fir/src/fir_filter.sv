`default_nettype none

// One NUM_TAPS-tap direct-form FIR filter, time-multiplexed over NUM_CHANNELS
// channels: a new sample every clock, channel (t mod NUM_CHANNELS), and one
// multiply per tap every clock. See README.md.
//
// Each tap's one-sample delay is NUM_CHANNELS clocks (fir_delay: registers for
// up to 2 channels, otherwise RAM). Coefficients are one per tap and channel
// in a RAM when COEF_PER_CHANNEL = 1 and NUM_CHANNELS > 1, otherwise one
// register per tap shared by all channels.
//
// y_o at clock t+LATENCY = sum over k of c[k][ch] * x_i(t - k*NUM_CHANNELS),
// where ch is the channel of x_i(t), LATENCY = 1 + MUL_LATENCY +
// clog2(NUM_TAPS) * ADD_LATENCY. "INT": y_o is the top WIDTH bits of the
// full-precision ACC_WIDTH-bit sum. "FP32"/"FP16": y_o is the sum.
module fir_filter #(
    parameter      DATA_TYPE        = "INT",
    parameter int  WIDTH            = 18,
    parameter int  NUM_TAPS         = 8,
    parameter int  NUM_CHANNELS     = 4,
    parameter bit  COEF_PER_CHANNEL = 1'b1,
    parameter      RAM_STYLE        = "AUTO",
    parameter      MULT_STYLE       = "dsp",
    parameter int  MUL_LATENCY      = 2,
    parameter int  ADD_LATENCY      = 1,
    // Derived (Quartus Lite has no localparam here); leave at the default.
    parameter  int TAP_AW           = (NUM_TAPS > 1) ? $clog2(NUM_TAPS) : 1,
    parameter  int CHAN_AW          = (NUM_CHANNELS > 1) ? $clog2(NUM_CHANNELS) : 1
) (
    input  wire logic               sys_clk,
    input  wire logic               sys_rst,
    input  wire logic [WIDTH-1:0]   x_i,
    // Coefficient write, already decoded for this filter.
    input  wire logic               coef_we_i,
    input  wire logic               coef_all_i,   // write every tap
    input  wire logic [TAP_AW-1:0]  coef_tap_i,
    input  wire logic [CHAN_AW-1:0] coef_chan_i,
    input  wire logic [WIDTH-1:0]   coef_i,
    output logic      [WIDTH-1:0]   y_o
);

    localparam bit COEF_RAM  = COEF_PER_CHANNEL && (NUM_CHANNELS > 1);
    localparam int ACC_WIDTH = 2 * WIDTH + $clog2(NUM_TAPS);
    localparam int SUM_WIDTH = (DATA_TYPE == "INT") ? ACC_WIDTH : WIDTH;
    localparam int P_WIDTH   = (DATA_TYPE == "INT") ? 2 * WIDTH : WIDTH;
    // Delay line RAM depth and pointer width (see fir_delay).
    localparam int DLY_DEPTH = (NUM_CHANNELS > 3) ? NUM_CHANNELS - 1 : 2;
    localparam int DLY_AW    = $clog2(DLY_DEPTH);

    // Local copies of the counters and coefficient write registers keep the
    // fan-out per filter; dont_merge stops Quartus sharing them between
    // filters. Each tap also has its own counters: the fitter packs RAMs that
    // share a clock and address nets into one memory block, so shared
    // counters would put several delay lines in one block.
    // chan_q is one channel ahead of x_i: the coefficient RAM read address.
    (* dont_merge *) logic [CHAN_AW-1:0] chan_q      [0:NUM_TAPS-1];
    (* dont_merge *) logic [DLY_AW-1:0]  dly_waddr_q [0:NUM_TAPS-1];
    (* dont_merge *) logic [DLY_AW-1:0]  dly_raddr_q [0:NUM_TAPS-1];

    always_ff @(posedge sys_clk or posedge sys_rst) begin
        for (int k = 0; k < NUM_TAPS; k++) begin
            if (sys_rst) begin
                chan_q[k]      <= CHAN_AW'(1 % NUM_CHANNELS);
                dly_waddr_q[k] <= '0;
                dly_raddr_q[k] <= DLY_AW'(1);
            end else begin
                chan_q[k]      <= (chan_q[k] == CHAN_AW'(NUM_CHANNELS - 1)) ? '0 : chan_q[k] + 1'b1;
                dly_waddr_q[k] <= (dly_waddr_q[k] == DLY_AW'(DLY_DEPTH - 1)) ? '0 : dly_waddr_q[k] + 1'b1;
                dly_raddr_q[k] <= (dly_raddr_q[k] == DLY_AW'(DLY_DEPTH - 1)) ? '0 : dly_raddr_q[k] + 1'b1;
            end
        end
    end

    (* dont_merge *) logic               cw_we_q, cw_all_q;
    (* dont_merge *) logic [TAP_AW-1:0]  cw_tap_q;
    (* dont_merge *) logic [WIDTH-1:0]   cw_data_q;

    always_ff @(posedge sys_clk or posedge sys_rst) begin
        if (sys_rst) cw_we_q <= 1'b0;
        else         cw_we_q <= coef_we_i;
    end

    always_ff @(posedge sys_clk) begin
        cw_all_q  <= coef_all_i;
        cw_tap_q  <= coef_tap_i;
        cw_data_q <= coef_i;
    end

    // Each tap's write enable is decoded into a register, so the data and
    // channel take one more register stage to stay aligned with it. Only
    // coefficient RAMs use the channel.
    (* dont_merge *) logic [WIDTH-1:0]   cw_data2_q;

    always_ff @(posedge sys_clk) begin
        cw_data2_q <= cw_data_q;
    end

    generate
        if (COEF_RAM) begin : g_cw_chan
            (* dont_merge *) logic [CHAN_AW-1:0] cw_chan_q, cw_chan2_q;

            always_ff @(posedge sys_clk) begin
                cw_chan_q  <= coef_chan_i;
                cw_chan2_q <= cw_chan_q;
            end
        end
    endgenerate

    logic [WIDTH-1:0]                x_q;
    logic [WIDTH-1:0]                tap  [0:NUM_TAPS-1];
    logic [WIDTH-1:0]                coef [0:NUM_TAPS-1];
    logic [P_WIDTH-1:0]              prod [0:NUM_TAPS-1];
    logic [NUM_TAPS-1:0][SUM_WIDTH-1:0] addend;
    logic [SUM_WIDTH-1:0]            sum;

    always_ff @(posedge sys_clk) begin
        x_q <= x_i;
    end

    genvar k;
    generate
        for (k = 0; k < NUM_TAPS; k++) begin : g_tap
            logic coef_we;

            always_ff @(posedge sys_clk or posedge sys_rst) begin
                if (sys_rst) coef_we <= 1'b0;
                else         coef_we <= cw_we_q && (cw_all_q || cw_tap_q == TAP_AW'(k));
            end

            if (k == 0) begin : g_first
                assign tap[k] = x_q;
            end else begin : g_delay
                fir_delay #(
                    .WIDTH     (WIDTH),
                    .DELAY     (NUM_CHANNELS),
                    .RAM_STYLE (RAM_STYLE)
                ) u_delay (
                    .sys_clk (sys_clk),
                    .waddr_i (dly_waddr_q[k]),
                    .raddr_i (dly_raddr_q[k]),
                    .d_i     (tap[k-1]),
                    .q_o     (tap[k])
                );
            end

            // Read two clocks ahead, through the RAM's output register:
            // coef[k] at clock t is for the channel of x_q and tap[k] at
            // clock t, i.e. of x_i at clock t-1, i.e. chan_q at clock t-2.
            if (COEF_RAM) begin : g_coef_ram
                logic [WIDTH-1:0] coef_rdata, coef_q;

                fir_ram #(
                    .WIDTH     (WIDTH),
                    .DEPTH     (NUM_CHANNELS),
                    .RAM_STYLE (RAM_STYLE)
                ) u_coef (
                    .sys_clk (sys_clk),
                    .we_i    (coef_we),
                    .waddr_i (g_cw_chan.cw_chan2_q),
                    .wdata_i (cw_data2_q),
                    .raddr_i (chan_q[k]),
                    .rdata_o (coef_rdata)
                );
                always_ff @(posedge sys_clk) begin
                    coef_q <= coef_rdata;
                end
                assign coef[k] = coef_q;
            end else begin : g_coef_reg
                logic [WIDTH-1:0] coef_q;
                always_ff @(posedge sys_clk) begin
                    if (coef_we) coef_q <= cw_data2_q;
                end
                assign coef[k] = coef_q;
            end

            fir_mul #(
                .DATA_TYPE  (DATA_TYPE),
                .WIDTH      (WIDTH),
                .MULT_STYLE (MULT_STYLE),
                .LATENCY    (MUL_LATENCY)
            ) u_mul (
                .sys_clk (sys_clk),
                .a_i     (tap[k]),
                .b_i     (coef[k]),
                .p_o     (prod[k])
            );

            if (DATA_TYPE == "INT") begin : g_sext
                assign addend[k] = SUM_WIDTH'(signed'(prod[k]));
            end else begin : g_fp
                assign addend[k] = prod[k];
            end
        end
    endgenerate

    fir_add_tree #(
        .DATA_TYPE   (DATA_TYPE),
        .WIDTH       (SUM_WIDTH),
        .NUM_INPUTS  (NUM_TAPS),
        .ADD_LATENCY (ADD_LATENCY)
    ) u_tree (
        .sys_clk (sys_clk),
        .d_i     (addend),
        .s_o     (sum)
    );

    assign y_o = sum[SUM_WIDTH-1 -: WIDTH];

endmodule

`default_nettype wire
