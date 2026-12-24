`default_nettype none

// A_WIDTH x B_WIDTH product in logic elements, LATENCY clocks (1 to 3); see
// fir_mult_dsp. b is split into 2^(LATENCY-1) slices; the first stage
// registers the product of a with each slice, and each later stage adds
// pairs, so a stage is a fraction of a multiplier deep.
(* multstyle = "logic" *)
module fir_mult_logic #(
    parameter int A_WIDTH = 18,
    parameter int B_WIDTH = 18,
    parameter bit SIGNED  = 1'b1,
    parameter int LATENCY = 1
) (
    input  wire logic                       sys_clk,
    input  wire logic [A_WIDTH-1:0]         a_i,
    input  wire logic [B_WIDTH-1:0]         b_i,
    output logic      [A_WIDTH+B_WIDTH-1:0] p_o
);

    localparam int P_WIDTH  = A_WIDTH + B_WIDTH;
    localparam int SLICES   = (LATENCY >= 3 && B_WIDTH >= 4) ? 4 : (LATENCY >= 2 && B_WIDTH >= 2) ? 2 : 1;
    localparam int SLICE_W  = (B_WIDTH + SLICES - 1) / SLICES;

    // Product of a with slice i of b, shifted into place. Slices below the
    // top are unsigned; the top one carries the sign of b.
    function automatic logic [P_WIDTH-1:0] partial(input logic [A_WIDTH-1:0] a,
                                                   input logic [B_WIDTH-1:0] b, input int i);
        logic [B_WIDTH-1:0] bs;
        logic [P_WIDTH-1:0] p;
        if (SIGNED) begin
            bs = $signed(b) >>> (i * SLICE_W);
            if (i < SLICES - 1) bs = bs & B_WIDTH'((64'd1 << SLICE_W) - 64'd1);
            p  = (i < SLICES - 1) ? P_WIDTH'($signed(a) * $signed({1'b0, bs}))
                                  : P_WIDTH'($signed(a) * $signed(bs));
        end else begin
            bs = b >> (i * SLICE_W);
            if (i < SLICES - 1) bs = bs & B_WIDTH'((64'd1 << SLICE_W) - 64'd1);
            p  = P_WIDTH'(a * bs);
        end
        return p << (i * SLICE_W);
    endfunction

    generate
        if (SLICES == 1) begin : g_one
            always_ff @(posedge sys_clk) begin
                if (SIGNED) p_o <= $signed(a_i) * $signed(b_i);
                else        p_o <= a_i * b_i;
            end
        end else if (SLICES == 2) begin : g_two
            logic [P_WIDTH-1:0] pp_q [0:1];
            always_ff @(posedge sys_clk) begin
                for (int i = 0; i < 2; i++) pp_q[i] <= partial(a_i, b_i, i);
                p_o <= pp_q[0] + pp_q[1];
            end
        end else begin : g_four
            logic [P_WIDTH-1:0] pp_q [0:3];
            logic [P_WIDTH-1:0] sum_q [0:1];
            always_ff @(posedge sys_clk) begin
                for (int i = 0; i < 4; i++) pp_q[i] <= partial(a_i, b_i, i);
                sum_q[0] <= pp_q[0] + pp_q[1];
                sum_q[1] <= pp_q[2] + pp_q[3];
                p_o      <= sum_q[0] + sum_q[1];
            end
        end
    endgenerate

endmodule

`default_nettype wire
