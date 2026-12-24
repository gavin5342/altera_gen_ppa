`default_nettype none

// Self-checking testbench for fir. Loads coefficients (a broadcast to every
// filter and tap, then individual writes over about half of them), drives
// random samples, and compares the output of every filter in the cascade
// against a cycle-accurate model on every clock once its inputs are known.
//
// Timing model (clock period p; p = 0 is the period in which sys_rst falls):
//   data_q(p)  = data_i driven in period p-1
//   x_f(p)     = data_q(p) ^ (y_{f-1}(p) & MIX_MASK)       (x_0 = data_q)
//   y_f(p)     = sum over k of c_f[k][(p-L) mod NUM_CHANNELS] * x_f(p-L-k*NUM_CHANNELS)
// with L = L_f = 1 + MUL_LATENCY + clog2(NUM_TAPS) * ADD_LATENCY, using
// LOGIC_MUL_LATENCY for the logic-multiplier filters. Floating-point
// products and sums are rounded one operation at a time, in the adder tree's
// pairing order, to nearest even with subnormals flushed to zero.
module fir_tb #(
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
    parameter int  OUT_WIDTH              = 0
);

    localparam bit  IS_INT      = (DATA_TYPE == "INT");
    localparam int  W           = (DATA_TYPE == "FP32") ? 32 : (DATA_TYPE == "FP16") ? 16 : MULT_WIDTH;
    localparam int  EXP_W       = (DATA_TYPE == "FP16") ? 5 : 8;
    // Floating-point format width; the FP model is unused for "INT".
    localparam int  FW          = IS_INT ? 32 : W;
    localparam int  MAN_W       = FW - 1 - EXP_W;
    localparam int  BIAS        = (1 << (EXP_W - 1)) - 1;
    localparam int  EXP_MAX     = (1 << EXP_W) - 1;
    localparam int  MUL_LATENCY = IS_INT ? 2 : 3;
    localparam int  ADD_LATENCY = IS_INT ? 1 : 3;
    localparam int  LEVELS      = $clog2(NUM_TAPS);
    localparam int  L_MAX       = 1 + ((LOGIC_MUL_LATENCY > MUL_LATENCY) ? LOGIC_MUL_LATENCY : MUL_LATENCY)
                                    + LEVELS * ADD_LATENCY;
    localparam int  ACC_W       = 2 * W + LEVELS;
    localparam int  F           = NUM_CHANNELS;
    localparam int  HIST        = L_MAX + (NUM_TAPS - 1) * F + 2;
    localparam logic [W-1:0] MIX_MASK = IS_INT ? '1 : W'((64'd1 << MAN_W) - 64'd1);
    localparam int  FILTER_AW   = (NUM_FILTERS > 1) ? $clog2(NUM_FILTERS) : 1;
    localparam int  TAP_AW      = (NUM_TAPS > 1) ? $clog2(NUM_TAPS) : 1;
    localparam int  CHAN_AW     = (F > 1) ? $clog2(F) : 1;
    localparam int  N           = COEF_LOAD_CLOCKS;
    localparam int  FILTER_PW   = (FILTER_AW + N - 1) / N;
    localparam int  TAP_PW      = (TAP_AW + N - 1) / N;
    localparam int  CHAN_PW     = (CHAN_AW + N - 1) / N;
    localparam int  COEF_PW     = (W + N - 1) / N;
    localparam int  OUT_W       = (OUT_WIDTH > 0) ? OUT_WIDTH : W;
    localparam int  NUM_VECTORS = 2000;

    localparam time CLK_PERIOD = 10ns;
    localparam time DRIVE_SKEW = 2ns;

    logic                 sys_clk = 1'b0;
    logic                 sys_rst = 1'b1;
    logic [W-1:0]         data_i  = '0;
    logic                 coef_we_i = 1'b0, coef_all_i = 1'b0;
    logic [FILTER_PW-1:0] coef_filter_i = '0;
    logic [TAP_PW-1:0]    coef_tap_i = '0;
    logic [CHAN_PW-1:0]   coef_chan_i = '0;
    logic [COEF_PW-1:0]   coef_i = '0;
    logic [OUT_W-1:0]     data_o;

    always #(CLK_PERIOD / 2) sys_clk = ~sys_clk;

    fir #(
        .DATA_TYPE              (DATA_TYPE),
        .MULT_WIDTH             (MULT_WIDTH),
        .NUM_TAPS               (NUM_TAPS),
        .NUM_FILTERS            (NUM_FILTERS),
        .NUM_CHANNELS           (NUM_CHANNELS),
        .NUM_COEF_REG_FILTERS   (NUM_COEF_REG_FILTERS),
        .RAM_STYLE              (RAM_STYLE),
        .NUM_LOGIC_RAM_FILTERS  (NUM_LOGIC_RAM_FILTERS),
        .LOGIC_RAM_STYLE        (LOGIC_RAM_STYLE),
        .NUM_LOGIC_MULT_FILTERS (NUM_LOGIC_MULT_FILTERS),
        .LOGIC_MUL_LATENCY      (LOGIC_MUL_LATENCY),
        .COEF_LOAD_CLOCKS       (COEF_LOAD_CLOCKS),
        .OUT_WIDTH              (OUT_WIDTH)
    ) dut (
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

    // ---------------------------------------------------------------- FP model

    function automatic real fp_to_real(input logic [FW-1:0] v);
        int  e;
        real m;
        e = int'(v[FW-2 -: EXP_W]);
        if (e == 0) return 0.0;
        m = 1.0 + real'(v[MAN_W-1:0]) / (2.0 ** MAN_W);
        m = m * (2.0 ** (e - BIAS));
        return v[FW-1] ? -m : m;
    endfunction

    // Rounds r to nearest even in the W-bit format; flushes results below
    // the smallest normal to zero and overflows to Inf. r is exact or
    // correctly rounded to double, and double has more than 2 * (MAN_W + 1)
    // + 2 significand bits, so rounding twice gives the correctly rounded
    // result.
    function automatic logic [FW-1:0] real_to_fp(input real r);
        logic [63:0] d;
        logic [52:0] sig;
        longint      mant, rem, half;
        int          e, drop;
        logic        s;
        d = $realtobits(r);
        s = d[63];
        if (d[62:52] == '0) return {s, {(FW-1){1'b0}}};
        sig  = {1'b1, d[51:0]};
        drop = 52 - MAN_W;
        mant = longint'(sig >> drop);
        rem  = longint'(sig & ((53'd1 << drop) - 53'd1));
        half = longint'(1) << (drop - 1);
        e    = int'(d[62:52]) - 1023 + BIAS;
        if (rem > half || (rem == half && mant[0])) mant++;
        if (mant == (longint'(1) << (MAN_W + 1))) begin
            mant = mant >> 1;
            e++;
        end
        if (e >= EXP_MAX) return {s, EXP_MAX[EXP_W-1:0], {MAN_W{1'b0}}};
        if (e <= 0)       return {s, {(FW-1){1'b0}}};
        return {s, e[EXP_W-1:0], mant[MAN_W-1:0]};
    endfunction

    // Random normal value with |v| in [2^-3, 2^4).
    function automatic logic [FW-1:0] rand_fp();
        logic [FW-1:0] v;
        v = FW'($urandom()) ^ (FW'($urandom()) << 16);
        v[FW-2 -: EXP_W] = EXP_W'(BIAS - 3 + $urandom_range(6));
        return v;
    endfunction

    function automatic logic [W-1:0] rand_value();
        return IS_INT ? W'({$urandom(), $urandom()}) : W'(rand_fp());
    endfunction

    // ---------------------------------------------------------------- model

    logic [W-1:0] coef_m [0:NUM_FILTERS-1][0:NUM_TAPS-1][0:F-1];
    logic [W-1:0] xh     [0:NUM_FILTERS-1][0:HIST-1];
    bit           xv     [0:NUM_FILTERS-1][0:HIST-1];
    logic [W-1:0] ym     [0:NUM_FILTERS-1];
    bit           yv     [0:NUM_FILTERS-1];
    logic [W-1:0] d_prev;           // data_i driven in the previous period
    bit           d_prev_valid = 1'b0;
    int           p = 0;            // current period
    int           coef_done = 1 << 30;
    int           errors = 0, checks = 0;

    // Filter f keeps a coefficient per tap and channel in RAM.
    function automatic bit coef_ram(input int f);
        return f >= NUM_COEF_REG_FILTERS && F > 1;
    endfunction

    // Latency of filter f from data_q to y[f].
    function automatic int lat(input int f);
        return 1 + ((f < NUM_LOGIC_MULT_FILTERS) ? LOGIC_MUL_LATENCY : MUL_LATENCY) + LEVELS * ADD_LATENCY;
    endfunction

    function automatic int hi(input int period);
        return ((period % HIST) + HIST) % HIST;
    endfunction

    function automatic logic [W-1:0] filter_model(input int f, input int period);
        int ch, q, L;
        L  = lat(f);
        ch = (period - L) % F;
        if (IS_INT) begin
            logic signed [63:0] acc;
            acc = 0;
            for (int k = 0; k < NUM_TAPS; k++) begin
                q   = period - L - k * F;
                acc = acc + 64'($signed(coef_m[f][k][ch])) * 64'($signed(xh[f][hi(q)]));
            end
            return acc[ACC_W-1 -: W];
        end else begin
            logic [FW-1:0] node [0:NUM_TAPS-1];
            int n;
            for (int k = 0; k < NUM_TAPS; k++) begin
                q       = period - L - k * F;
                node[k] = real_to_fp(fp_to_real(coef_m[f][k][ch]) * fp_to_real(xh[f][hi(q)]));
            end
            n = NUM_TAPS;
            while (n > 1) begin
                for (int i = 0; i < (n + 1) / 2; i++)
                    node[i] = (2 * i + 1 < n)
                            ? real_to_fp(fp_to_real(node[2*i]) + fp_to_real(node[2*i+1]))
                            : node[2*i];
                n = (n + 1) / 2;
            end
            return W'(node[0]);
        end
    endfunction

    function automatic bit model_valid(input int f, input int period);
        int q, L;
        L = lat(f);
        if (period - L < coef_done) return 1'b0;
        for (int k = 0; k < NUM_TAPS; k++) begin
            q = period - L - k * F;
            if (q < 0 || !xv[f][hi(q)]) return 1'b0;
        end
        return 1'b1;
    endfunction

    // data_o is the last filter's output XOR-folded to OUT_W bits.
    function automatic logic [OUT_W-1:0] fold(input logic [W-1:0] y);
        logic [OUT_W-1:0] r;
        r = '0;
        for (int i = 0; i < W; i++) r[i % OUT_W] ^= y[i];
        return r;
    endfunction

    function automatic bit same(input logic [W-1:0] a, input logic [W-1:0] b);
        // Floating-point +0 and -0 compare equal.
        if (!IS_INT && a[W-2:0] == '0 && b[W-2:0] == '0) return 1'b1;
        return a === b;
    endfunction

    // Called just after the edge that starts period p: checks every filter
    // output and records the filter inputs of period p.
    task automatic model_period();
        for (int f = 0; f < NUM_FILTERS; f++) begin
            yv[f] = model_valid(f, p);
            if (yv[f]) begin
                ym[f] = filter_model(f, p);
                checks++;
                if (!same(dut.y[f], ym[f])) begin
                    if (errors < 10)
                        $error("p=%0d filter %0d: y = %h, expected %h", p, f, dut.y[f], ym[f]);
                    errors++;
                end
            end
        end
        // Floating-point -0 folds differently from +0, so compare data_o
        // only when the filter output itself matched bit for bit.
        if (yv[NUM_FILTERS-1] && dut.y[NUM_FILTERS-1] === ym[NUM_FILTERS-1]
                && data_o !== fold(ym[NUM_FILTERS-1])) begin
            if (errors < 10) $error("p=%0d: data_o = %h, expected %h", p, data_o, fold(ym[NUM_FILTERS-1]));
            errors++;
        end
        for (int f = 0; f < NUM_FILTERS; f++) begin
            xv[f][hi(p)] = d_prev_valid && (f == 0 || yv[f == 0 ? 0 : f-1]);
            xh[f][hi(p)] = (f == 0) ? d_prev : d_prev ^ (ym[f == 0 ? 0 : f-1] & MIX_MASK);
        end
    endtask

    // Ends the current period: data_i and the coefficient write inputs set
    // before this are sampled at the coming edge.
    task automatic next_period();
        d_prev       = data_i;
        d_prev_valid = 1'b1;
        @(posedge sys_clk);
        p++;
        #DRIVE_SKEW;
        model_period();
        data_i    = rand_value();
        coef_we_i = 1'b0;
    endtask

    task automatic write_coef(input bit all, input int f, input int k, input int ch,
                              input logic [W-1:0] value);
        // Each field goes out over N clocks, most significant chunk first;
        // coef_we_i and coef_all_i go with the last chunk.
        for (int j = N - 1; j >= 0; j--) begin
            coef_filter_i = FILTER_PW'(64'(FILTER_AW'(f)) >> (j * FILTER_PW));
            coef_tap_i    = TAP_PW'(64'(TAP_AW'(k)) >> (j * TAP_PW));
            coef_chan_i   = CHAN_PW'(64'(CHAN_AW'(ch)) >> (j * CHAN_PW));
            coef_i        = COEF_PW'(64'(value) >> (j * COEF_PW));
            if (j > 0) next_period();
        end
        coef_we_i  = 1'b1;
        coef_all_i = all;
        for (int ff = 0; ff < NUM_FILTERS; ff++)
            for (int kk = 0; kk < NUM_TAPS; kk++)
                if (all || (ff == f && kk == k))
                    for (int c = 0; c < F; c++)
                        if (!coef_ram(ff) || c == ch)
                            coef_m[ff][kk][c] = value;
        next_period();
    endtask

    initial begin
        $display("fir_tb: DATA_TYPE=%s MULT_WIDTH=%0d NUM_TAPS=%0d NUM_FILTERS=%0d NUM_CHANNELS=%0d COEF_REG=%0d RAM_STYLE=%s LOGIC_RAM=%0d LOGIC_MULT=%0d LOGIC_MUL_LATENCY=%0d COEF_LOAD_CLOCKS=%0d OUT_WIDTH=%0d",
                 DATA_TYPE, MULT_WIDTH, NUM_TAPS, NUM_FILTERS, NUM_CHANNELS, NUM_COEF_REG_FILTERS,
                 RAM_STYLE, NUM_LOGIC_RAM_FILTERS, NUM_LOGIC_MULT_FILTERS, LOGIC_MUL_LATENCY, COEF_LOAD_CLOCKS, OUT_WIDTH);

        repeat (3) @(posedge sys_clk);
        #DRIVE_SKEW;
        sys_rst = 1'b0;     // period 0

        // Broadcast one coefficient per channel, then overwrite about half of
        // the individual coefficients.
        for (int c = 0; c < F; c++)
            write_coef(1'b1, 0, 0, c, rand_value());
        for (int f = 0; f < NUM_FILTERS; f++)
            for (int k = 0; k < NUM_TAPS; k++)
                for (int c = 0; c < (coef_ram(f) ? F : 1); c++)
                    if ($urandom_range(1))
                        write_coef(1'b0, f, k, c, rand_value());
        // The last write reaches the coefficient store 4 clocks later.
        coef_done = p + 5;

        while (checks < NUM_VECTORS * NUM_FILTERS)
            next_period();

        if (errors == 0)
            $display("TEST PASSED (%0d checks)", checks);
        else
            $display("TEST FAILED: %0d error(s) in %0d checks", errors, checks);
        $finish;
    end

endmodule

`default_nettype wire
