`default_nettype none

// DEPTH-stage register pipeline; DEPTH = 0 is a wire.
module fir_pipe #(
    parameter int WIDTH = 8,
    parameter int DEPTH = 1
) (
    input  wire logic             sys_clk,
    input  wire logic [WIDTH-1:0] d_i,
    output logic      [WIDTH-1:0] q_o
);

    generate
        if (DEPTH == 0) begin : g_wire
            assign q_o = d_i;
        end else begin : g_regs
            logic [WIDTH-1:0] stage_q [0:DEPTH-1];

            always_ff @(posedge sys_clk) begin
                stage_q[0] <= d_i;
                for (int i = 1; i < DEPTH; i++)
                    stage_q[i] <= stage_q[i-1];
            end

            assign q_o = stage_q[DEPTH-1];
        end
    endgenerate

endmodule

`default_nettype wire
