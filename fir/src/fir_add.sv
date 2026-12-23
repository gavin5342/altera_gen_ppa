`default_nettype none

// Pipelined adder, LATENCY clocks from a_i/b_i to s_o.
//   DATA_TYPE "INT":  WIDTH-bit two's complement sum, wraps on overflow.
//                     LATENCY >= 1.
//   DATA_TYPE "FP32", "FP16": IEEE 754 binary32 / binary16 sum, rounded to
//                     nearest even (see fir_fp_add). LATENCY >= 3.
module fir_add #(
    parameter     DATA_TYPE = "INT",
    parameter int WIDTH     = 40,
    parameter int LATENCY   = 1
) (
    input  wire logic             sys_clk,
    input  wire logic [WIDTH-1:0] a_i,
    input  wire logic [WIDTH-1:0] b_i,
    output logic      [WIDTH-1:0] s_o
);

    logic [WIDTH-1:0] s;

    generate
        if (DATA_TYPE == "INT") begin : g_int
            logic [WIDTH-1:0] sum_q;
            always_ff @(posedge sys_clk) sum_q <= a_i + b_i;
            assign s = sum_q;

            fir_pipe #(.WIDTH(WIDTH), .DEPTH(LATENCY - 1)) u_out (
                .sys_clk (sys_clk),
                .d_i     (s),
                .q_o     (s_o)
            );
        end else begin : g_fp
            localparam int EXP_W = (DATA_TYPE == "FP16") ? 5 : 8;

            fir_fp_add #(
                .EXP_W (EXP_W),
                .MAN_W (WIDTH - 1 - EXP_W)
            ) u_fp_add (
                .sys_clk (sys_clk),
                .a_i     (a_i),
                .b_i     (b_i),
                .s_o     (s)
            );

            fir_pipe #(.WIDTH(WIDTH), .DEPTH(LATENCY - 3)) u_out (
                .sys_clk (sys_clk),
                .d_i     (s),
                .q_o     (s_o)
            );
        end
    endgenerate

endmodule

`default_nettype wire
