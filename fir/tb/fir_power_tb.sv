`default_nettype none

// Power stimulus for the gate-level (post-fit) fir netlist: resets, loads
// one random coefficient per channel into every filter and tap (coef_all_i,
// NUM_CHANNELS x COEF_LOAD_CLOCKS clocks), and drives random samples on data_i for the whole
// run, NUM_CYCLES clocks at CLK_PERIOD_PS, while the simulator records every
// node to a VCD. No checking: functional correctness is covered by fir_tb.
// Floating-point samples and coefficients are normal numbers with magnitude
// in [2^-3, 2^4), so the filters neither overflow nor flush to zero.
//
// The design parameters must match the build (synth/build.sh passes them);
// the netlist itself has them built in. The clock starts after SETTLE_PS so
// the netlist's initial X values settle; the power analysis window starts at
// SETTLE_PS, so the coefficient load is included in it.
module fir_power_tb #(
    parameter      DATA_TYPE              = "INT",
    parameter int  MULT_WIDTH             = 18,
    parameter int  NUM_TAPS               = 8,
    parameter int  NUM_FILTERS            = 2,
    parameter int  NUM_CHANNELS           = 4,
    parameter int  NUM_COEF_REG_FILTERS   = 0,
    parameter      RAM_STYLE              = "AUTO",
    parameter int  NUM_LOGIC_RAM_FILTERS  = 0,
    parameter      LOGIC_RAM_STYLE        = "logic",
    parameter int  NUM_LOGIC_MULT_FILTERS = 0,
    parameter int  LOGIC_MUL_LATENCY      = (DATA_TYPE == "INT") ? 2 : 3,
    parameter int  COEF_LOAD_CLOCKS       = 1,
    parameter int  OUT_WIDTH              = 0,
    parameter int  CLK_PERIOD_PS          = 20000,
    parameter int  NUM_CYCLES             = 1000,
    parameter int  SETTLE_PS              = 100000
);

    localparam bit IS_INT    = (DATA_TYPE == "INT");
    localparam int W         = (DATA_TYPE == "FP32") ? 32 : (DATA_TYPE == "FP16") ? 16 : MULT_WIDTH;
    localparam int EXP_W     = (DATA_TYPE == "FP16") ? 5 : 8;
    localparam int FW        = IS_INT ? 32 : W;
    localparam int BIAS      = (1 << (EXP_W - 1)) - 1;
    localparam int FILTER_AW = (NUM_FILTERS > 1) ? $clog2(NUM_FILTERS) : 1;
    localparam int TAP_AW    = (NUM_TAPS > 1) ? $clog2(NUM_TAPS) : 1;
    localparam int CHAN_AW   = (NUM_CHANNELS > 1) ? $clog2(NUM_CHANNELS) : 1;
    localparam int N         = COEF_LOAD_CLOCKS;
    localparam int FILTER_PW = (FILTER_AW + N - 1) / N;
    localparam int TAP_PW    = (TAP_AW + N - 1) / N;
    localparam int CHAN_PW   = (CHAN_AW + N - 1) / N;
    localparam int COEF_PW   = (W + N - 1) / N;
    localparam int OUT_W     = (OUT_WIDTH > 0) ? OUT_WIDTH : W;

    localparam realtime HALF_PERIOD = CLK_PERIOD_PS * 0.5ps;

    logic                 sys_clk       = 1'b0;
    logic                 sys_rst       = 1'b1;
    logic [W-1:0]         data_i        = '0;
    logic                 coef_we_i     = 1'b0;
    logic                 coef_all_i    = 1'b0;
    logic [FILTER_PW-1:0] coef_filter_i = '0;
    logic [TAP_PW-1:0]    coef_tap_i    = '0;
    logic [CHAN_PW-1:0]   coef_chan_i   = '0;
    logic [COEF_PW-1:0]   coef_i        = '0;
    wire  [OUT_W-1:0]     data_o;
    logic [W-1:0]         coef_value;

    initial begin
        #(SETTLE_PS * 1ps);
        forever #(HALF_PERIOD) sys_clk = ~sys_clk;
    end

    fir dut (
        .sys_clk       (sys_clk),
        .sys_rst       (sys_rst),
        .data_i        (data_i),
        .coef_we_i     (coef_we_i),
        .coef_all_i    (coef_all_i),
        .coef_filter_i (coef_filter_i),
        .coef_tap_i    (coef_tap_i),
        .coef_chan_i   (coef_chan_i),
        .coef_i        (coef_i),
        .data_o        (data_o)
    );

    function automatic logic [W-1:0] rand_value();
        logic [FW-1:0] v;
        if (IS_INT) return W'({$urandom(), $urandom()});
        v = FW'($urandom());
        v[FW-2 -: EXP_W] = EXP_W'(BIAS - 3 + $urandom_range(6));
        return W'(v);
    endfunction

    initial begin
        $display("fir_power_tb: DATA_TYPE=%s MULT_WIDTH=%0d NUM_TAPS=%0d NUM_FILTERS=%0d NUM_CHANNELS=%0d CLK_PERIOD_PS=%0d NUM_CYCLES=%0d",
                 DATA_TYPE, MULT_WIDTH, NUM_TAPS, NUM_FILTERS, NUM_CHANNELS, CLK_PERIOD_PS, NUM_CYCLES);
        // Inputs change on the falling edge, half a period from either
        // capturing edge, like data launched by an upstream register.
        @(negedge sys_clk);
        sys_rst = 1'b0;
        // Each coefficient write field goes out over N clocks, most
        // significant chunk first, with coef_we_i on the last chunk.
        for (int n = 0; n < NUM_CYCLES; n++) begin
            int c, j;
            c = n / N;
            j = N - 1 - n % N;
            data_i    = rand_value();
            coef_we_i = (c < NUM_CHANNELS) && (j == 0);
            if (c < NUM_CHANNELS) begin
                if (j == N - 1) coef_value = rand_value();
                coef_all_i  = 1'b1;
                coef_chan_i = CHAN_PW'(64'(CHAN_AW'(c)) >> (j * CHAN_PW));
                coef_i      = COEF_PW'(64'(coef_value) >> (j * COEF_PW));
            end else begin
                coef_all_i = 1'b0;
            end
            @(negedge sys_clk);
        end
        $finish;
    end

endmodule

`default_nettype wire
