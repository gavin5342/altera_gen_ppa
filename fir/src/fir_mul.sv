`default_nettype none

// Pipelined multiplier, LATENCY clocks from a_i/b_i to p_o.
//   DATA_TYPE "INT":  signed WIDTH x WIDTH -> 2*WIDTH-bit full product.
//                     LATENCY >= 1; with LATENCY >= 2 the inputs are
//                     registered too, matching the DSP block input and
//                     output registers. In logic, up to 3 of the LATENCY
//                     stages are inside the multiplier instead (see
//                     fir_mult_logic), with no input registers.
//   DATA_TYPE "FP32", "FP16": IEEE 754 binary32 / binary16 product, rounded
//                     to nearest even (see fir_fp_mul). LATENCY >= 3.
// MULT_STYLE "dsp" or "logic" picks fir_mult_dsp or fir_mult_logic.
module fir_mul #(
    parameter      DATA_TYPE  = "INT",
    parameter int  WIDTH      = 18,
    parameter      MULT_STYLE = "dsp",
    parameter int  LATENCY    = 2,
    // Derived (Quartus Lite has no localparam here); leave at the default.
    parameter  int P_WIDTH    = (DATA_TYPE == "INT") ? 2 * WIDTH : WIDTH
) (
    input  wire logic               sys_clk,
    input  wire logic [WIDTH-1:0]   a_i,
    input  wire logic [WIDTH-1:0]   b_i,
    output logic      [P_WIDTH-1:0] p_o
);

    generate
        if (DATA_TYPE == "INT") begin : g_int
            localparam int IN_REGS  = (LATENCY >= 2 && MULT_STYLE != "logic") ? 1 : 0;
            localparam int MULT_LAT = (MULT_STYLE != "logic") ? 1 : (LATENCY >= 3) ? 3 : LATENCY;

            logic [2*WIDTH-1:0] ab;
            logic [P_WIDTH-1:0] p;

            fir_pipe #(.WIDTH(2 * WIDTH), .DEPTH(IN_REGS)) u_in (
                .sys_clk (sys_clk),
                .d_i     ({a_i, b_i}),
                .q_o     (ab)
            );

            if (MULT_STYLE == "logic") begin : g_logic
                fir_mult_logic #(
                    .A_WIDTH (WIDTH),
                    .B_WIDTH (WIDTH),
                    .SIGNED  (1'b1),
                    .LATENCY (MULT_LAT)
                ) u_mult (
                    .sys_clk (sys_clk),
                    .a_i     (ab[2*WIDTH-1:WIDTH]),
                    .b_i     (ab[WIDTH-1:0]),
                    .p_o     (p)
                );
            end else begin : g_dsp
                fir_mult_dsp #(.A_WIDTH(WIDTH), .B_WIDTH(WIDTH), .SIGNED(1'b1)) u_mult (
                    .sys_clk (sys_clk),
                    .a_i     (ab[2*WIDTH-1:WIDTH]),
                    .b_i     (ab[WIDTH-1:0]),
                    .p_o     (p)
                );
            end

            fir_pipe #(.WIDTH(P_WIDTH), .DEPTH(LATENCY - MULT_LAT - IN_REGS)) u_out (
                .sys_clk (sys_clk),
                .d_i     (p),
                .q_o     (p_o)
            );
        end else begin : g_fp
            localparam int EXP_W = (DATA_TYPE == "FP16") ? 5 : 8;

            logic [WIDTH-1:0] p;

            fir_fp_mul #(
                .EXP_W      (EXP_W),
                .MAN_W      (WIDTH - 1 - EXP_W),
                .MULT_STYLE (MULT_STYLE)
            ) u_fp_mul (
                .sys_clk (sys_clk),
                .a_i     (a_i),
                .b_i     (b_i),
                .p_o     (p)
            );

            fir_pipe #(.WIDTH(WIDTH), .DEPTH(LATENCY - 3)) u_out (
                .sys_clk (sys_clk),
                .d_i     (p),
                .q_o     (p_o)
            );
        end
    endgenerate

endmodule

`default_nettype wire
