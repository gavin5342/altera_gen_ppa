`default_nettype none

// Registered A_WIDTH x B_WIDTH product in DSP blocks. Separate from
// fir_mult_logic because Quartus applies multstyle to every instance of the
// entity that contains it, whatever the instance's parameters.
(* multstyle = "dsp" *)
module fir_mult_dsp #(
    parameter int A_WIDTH = 18,
    parameter int B_WIDTH = 18,
    parameter bit SIGNED  = 1'b1
) (
    input  wire logic                       sys_clk,
    input  wire logic [A_WIDTH-1:0]         a_i,
    input  wire logic [B_WIDTH-1:0]         b_i,
    output logic      [A_WIDTH+B_WIDTH-1:0] p_o
);

    always_ff @(posedge sys_clk) begin
        if (SIGNED) p_o <= $signed(a_i) * $signed(b_i);
        else        p_o <= a_i * b_i;
    end

endmodule

`default_nettype wire
