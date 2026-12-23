`default_nettype none

// IEEE 754 floating-point adder, 1 sign, EXP_W exponent and MAN_W fraction
// bits (8/23 = binary32, 5/10 = binary16). Portable soft logic.
// Round to nearest, ties to even, with guard, round and sticky bits.
// Simplifications:
//   - subnormal inputs are read as zero and subnormal results flush to zero;
//   - an Inf or NaN input gives the larger-magnitude operand (no NaN is
//     produced, Inf - Inf gives Inf);
//   - overflow gives Inf.
// Latency 3: operand swap, alignment and add, normalize/round/pack.
module fir_fp_add #(
    parameter int EXP_W  = 8,
    parameter int MAN_W  = 23,
    // Derived (Quartus Lite has no localparam here); leave at the default.
    parameter  int WIDTH = 1 + EXP_W + MAN_W
) (
    input  wire logic             sys_clk,
    input  wire logic [WIDTH-1:0] a_i,
    input  wire logic [WIDTH-1:0] b_i,
    output logic      [WIDTH-1:0] s_o
);

    localparam int M       = MAN_W + 1;           // significand incl. hidden bit
    localparam int SW      = M + 4;               // carry, significand, G, R, S
    localparam int E_W     = EXP_W + 2;           // signed exponent arithmetic
    localparam int EXP_MAX = (1 << EXP_W) - 1;
    localparam int LZ_W    = $clog2(SW);

    // Stage 1: order the operands by magnitude, |big| >= |small|. Subnormals
    // are zeroed first so they compare as zero.
    logic [WIDTH-1:0] a, b;
    logic             swap;
    logic [EXP_W-1:0] diff;

    always_comb begin
        a = a_i;
        b = b_i;
        if (a[WIDTH-2 -: EXP_W] == '0) a[MAN_W-1:0] = '0;
        if (b[WIDTH-2 -: EXP_W] == '0) b[MAN_W-1:0] = '0;
        swap = b[WIDTH-2:0] > a[WIDTH-2:0];
        diff = swap ? b[WIDTH-2 -: EXP_W] - a[WIDTH-2 -: EXP_W]
                    : a[WIDTH-2 -: EXP_W] - b[WIDTH-2 -: EXP_W];
    end

    logic [WIDTH-1:0] big_q, small_q;
    logic [EXP_W-1:0] diff_q;

    always_ff @(posedge sys_clk) begin
        big_q   <= swap ? b : a;
        small_q <= swap ? a : b;
        diff_q  <= diff;
    end

    // Stage 2: align the smaller significand (shifted-out bits collapse into
    // the sticky bit) and add or subtract.
    logic [EXP_W-1:0]   e_big;
    logic [M-1:0]       m_big, m_small;
    logic [EXP_W-1:0]   shift;
    logic [2*M+2:0]     wide;
    logic [SW-1:0]      a_ext, b_ext, sum;

    always_comb begin
        e_big   = big_q[WIDTH-2 -: EXP_W];
        m_big   = {(e_big != '0), big_q[MAN_W-1:0]};
        m_small = {(small_q[WIDTH-2 -: EXP_W] != '0), small_q[MAN_W-1:0]};
        // Shifts beyond M + 3 only move bits further into the sticky bit.
        shift   = (diff_q > EXP_W'(M + 3)) ? EXP_W'(M + 3) : diff_q;
        wide    = {m_small, {(M + 3){1'b0}}} >> shift;
        a_ext   = {1'b0, m_big, 3'b000};
        b_ext   = {1'b0, wide[2*M+2 -: M+3]};
        b_ext[0] = b_ext[0] | (|wide[M-1:0]);
        sum     = (big_q[WIDTH-1] ^ small_q[WIDTH-1]) ? a_ext - b_ext : a_ext + b_ext;
    end

    logic [SW-1:0]    sum_q;
    logic [EXP_W-1:0] e_big_q;
    logic             sign_q, zero_sign_q, special_q;

    always_ff @(posedge sys_clk) begin
        sum_q       <= sum;
        e_big_q     <= e_big;
        sign_q      <= big_q[WIDTH-1];
        zero_sign_q <= big_q[WIDTH-1] & small_q[WIDTH-1];
        special_q   <= (e_big == EXP_MAX[EXP_W-1:0]);
    end

    // Stage 3: normalize so the hidden bit is at SW-2, round, pack.
    function automatic logic [LZ_W-1:0] leading_zeros(input logic [SW-2:0] v);
        leading_zeros = LZ_W'(SW - 1);
        for (int i = 0; i < SW - 1; i++)
            if (v[i]) leading_zeros = LZ_W'(SW - 2 - i);
    endfunction

    logic [SW-2:0]         norm;
    logic signed [E_W-1:0] exp_n;
    logic [LZ_W-1:0]       lz;
    logic [M-1:0]          mant;
    logic                  round_up;
    logic [M:0]            mant_r;
    logic [WIDTH-1:0]      result;

    always_comb begin
        lz = leading_zeros(sum_q[SW-2:0]);
        if (sum_q[SW-1]) begin
            norm    = sum_q[SW-1:1];
            norm[0] = sum_q[1] | sum_q[0];
            exp_n   = E_W'(e_big_q) + E_W'(1);
        end else begin
            norm  = sum_q[SW-2:0] << lz;
            exp_n = E_W'(e_big_q) - E_W'(lz);
        end
        mant     = norm[SW-2 -: M];
        round_up = norm[2] & (norm[1] | norm[0] | mant[0]);
        mant_r   = {1'b0, mant} + (M+1)'(round_up);
        if (mant_r[M])
            exp_n = exp_n + E_W'(1);

        if (special_q)
            result = {sign_q, EXP_MAX[EXP_W-1:0], {MAN_W{1'b0}}};
        else if (sum_q == '0)
            result = {zero_sign_q, {(WIDTH-1){1'b0}}};
        else if (exp_n >= E_W'(EXP_MAX))
            result = {sign_q, EXP_MAX[EXP_W-1:0], {MAN_W{1'b0}}};
        else if (exp_n <= E_W'(0))
            result = {sign_q, {(WIDTH-1){1'b0}}};
        else
            result = {sign_q, exp_n[EXP_W-1:0], mant_r[MAN_W-1:0]};
    end

    always_ff @(posedge sys_clk) begin
        s_o <= result;
    end

endmodule

`default_nettype wire
