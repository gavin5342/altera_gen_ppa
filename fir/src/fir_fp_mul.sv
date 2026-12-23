`default_nettype none

// IEEE 754 floating-point multiplier, 1 sign, EXP_W exponent and MAN_W
// fraction bits (8/23 = binary32, 5/10 = binary16). Portable soft logic: the
// significand product maps to DSP blocks (MULT_STYLE "dsp") or logic.
// Round to nearest, ties to even. Simplifications:
//   - subnormal inputs are read as zero and subnormal results flush to zero;
//   - an Inf or NaN input gives Inf (no NaN is produced);
//   - overflow gives Inf.
// Latency 3: input registers, product register, rounded result register.
module fir_fp_mul #(
    parameter int EXP_W      = 8,
    parameter int MAN_W      = 23,
    parameter     MULT_STYLE = "dsp",
    // Derived (Quartus Lite has no localparam here); leave at the default.
    parameter  int WIDTH     = 1 + EXP_W + MAN_W
) (
    input  wire logic             sys_clk,
    input  wire logic [WIDTH-1:0] a_i,
    input  wire logic [WIDTH-1:0] b_i,
    output logic      [WIDTH-1:0] p_o
);

    localparam int M       = MAN_W + 1;           // significand incl. hidden bit
    localparam int E_W     = EXP_W + 2;           // signed exponent arithmetic
    localparam int BIAS    = (1 << (EXP_W - 1)) - 1;
    localparam int EXP_MAX = (1 << EXP_W) - 1;

    // Stage 1: input registers.
    logic [WIDTH-1:0] a_q, b_q;
    always_ff @(posedge sys_clk) begin
        a_q <= a_i;
        b_q <= b_i;
    end

    logic [EXP_W-1:0] ea, eb;
    logic [M-1:0]     ma, mb;
    always_comb begin
        ea = a_q[WIDTH-2 -: EXP_W];
        eb = b_q[WIDTH-2 -: EXP_W];
        ma = {(ea != '0), a_q[MAN_W-1:0]};
        mb = {(eb != '0), b_q[MAN_W-1:0]};
    end

    // Stage 2: significand product and exponent sum.
    logic                  sign_q, zero_q, special_q;
    logic signed [E_W-1:0] exp_q;
    logic        [2*M-1:0] prod;

    always_ff @(posedge sys_clk) begin
        sign_q    <= a_q[WIDTH-1] ^ b_q[WIDTH-1];
        zero_q    <= (ea == '0) || (eb == '0);
        special_q <= (ea == EXP_MAX[EXP_W-1:0]) || (eb == EXP_MAX[EXP_W-1:0]);
        exp_q     <= E_W'(ea) + E_W'(eb) - E_W'(BIAS);
    end

    generate
        if (MULT_STYLE == "logic") begin : g_logic
            fir_mult_logic #(.A_WIDTH(M), .B_WIDTH(M), .SIGNED(1'b0)) u_mult (
                .sys_clk (sys_clk),
                .a_i     (ma),
                .b_i     (mb),
                .p_o     (prod)
            );
        end else begin : g_dsp
            fir_mult_dsp #(.A_WIDTH(M), .B_WIDTH(M), .SIGNED(1'b0)) u_mult (
                .sys_clk (sys_clk),
                .a_i     (ma),
                .b_i     (mb),
                .p_o     (prod)
            );
        end
    endgenerate

    // Stage 3: normalize (product is in [1, 4)), round, pack.
    logic [M-1:0]          mant;
    logic                  guard, sticky, round_up;
    logic [M:0]            mant_r;
    logic signed [E_W-1:0] exp_n;
    logic [WIDTH-1:0]      result;

    always_comb begin
        if (prod[2*M-1]) begin
            mant   = prod[2*M-1 -: M];
            guard  = prod[M-1];
            sticky = |prod[M-2:0];
            exp_n  = exp_q + E_W'(1);
        end else begin
            mant   = prod[2*M-2 -: M];
            guard  = prod[M-2];
            sticky = |prod[M-3:0];
            exp_n  = exp_q;
        end
        round_up = guard & (sticky | mant[0]);
        mant_r   = {1'b0, mant} + (M+1)'(round_up);
        if (mant_r[M])
            exp_n = exp_n + E_W'(1);

        if (special_q || exp_n >= E_W'(EXP_MAX))
            result = {sign_q, EXP_MAX[EXP_W-1:0], {MAN_W{1'b0}}};
        else if (zero_q || exp_n <= E_W'(0))
            result = {sign_q, {(WIDTH-1){1'b0}}};
        else
            result = {sign_q, exp_n[EXP_W-1:0], mant_r[MAN_W-1:0]};
    end

    always_ff @(posedge sys_clk) begin
        p_o <= result;
    end

endmodule

`default_nettype wire
