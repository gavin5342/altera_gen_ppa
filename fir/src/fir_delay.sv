`default_nettype none

// Delays d_i by exactly DELAY clocks (DELAY >= 1).
// DELAY <= 2: a register chain. Otherwise a circular buffer in a RAM of
// DELAY - 1 words, followed by an output register. The caller supplies the
// buffer pointers so that every delay line of a filter shares one counter:
// waddr_i steps 0 .. DELAY-2 and wraps, raddr_i = waddr_i + 1 (mod DELAY-1).
// The word read at raddr_i was written DELAY - 2 clocks earlier; the RAM read
// and output registers add 2 clocks.
module fir_delay #(
    parameter int  WIDTH     = 8,
    parameter int  DELAY     = 4,
    parameter      RAM_STYLE = "AUTO",
    // Derived (Quartus Lite has no localparam here); leave at the default.
    parameter  int DEPTH     = (DELAY > 3) ? DELAY - 1 : 2,
    parameter  int AW        = $clog2(DEPTH)
) (
    input  wire logic             sys_clk,
    input  wire logic [AW-1:0]    waddr_i,
    input  wire logic [AW-1:0]    raddr_i,
    input  wire logic [WIDTH-1:0] d_i,
    output logic      [WIDTH-1:0] q_o
);

    generate
        if (DELAY <= 2) begin : g_regs
            fir_pipe #(
                .WIDTH (WIDTH),
                .DEPTH (DELAY)
            ) u_pipe (
                .sys_clk (sys_clk),
                .d_i     (d_i),
                .q_o     (q_o)
            );
        end else begin : g_ram
            logic [WIDTH-1:0] rdata;

            fir_ram #(
                .WIDTH     (WIDTH),
                .DEPTH     (DELAY - 1),
                .RAM_STYLE (RAM_STYLE)
            ) u_ram (
                .sys_clk (sys_clk),
                .we_i    (1'b1),
                .waddr_i (waddr_i),
                .wdata_i (d_i),
                .raddr_i (raddr_i),
                .rdata_o (rdata)
            );

            always_ff @(posedge sys_clk) begin
                q_o <= rdata;
            end
        end
    endgenerate

endmodule

`default_nettype wire
