`default_nettype none

// Pipelined binary adder tree: s_o = sum of the NUM_INPUTS words in d_i,
// LATENCY = clog2(NUM_INPUTS) * ADD_LATENCY clocks after d_i.
// Level l pairs element 2i with 2i+1 of level l-1; an odd last element is
// delayed by ADD_LATENCY and passed up, so the floating-point summation
// order is fixed (fir_tb models it).
module fir_add_tree #(
    parameter     DATA_TYPE   = "INT",
    parameter int WIDTH       = 40,
    parameter int NUM_INPUTS  = 8,
    parameter int ADD_LATENCY = 1
) (
    input  wire logic                            sys_clk,
    input  wire logic [NUM_INPUTS-1:0][WIDTH-1:0] d_i,
    output logic      [WIDTH-1:0]                s_o
);

    localparam int LEVELS = $clog2(NUM_INPUTS);

    // Number of elements at level l.
    function automatic int level_size(input int l);
        return (NUM_INPUTS + (1 << l) - 1) >> l;
    endfunction

    logic [WIDTH-1:0] node [0:LEVELS][0:NUM_INPUTS-1];

    genvar l, i;
    generate
        for (i = 0; i < NUM_INPUTS; i++) begin : g_leaf
            assign node[0][i] = d_i[i];
        end

        for (l = 1; l <= LEVELS; l++) begin : g_level
            for (i = 0; i < level_size(l); i++) begin : g_node
                if (2 * i + 1 < level_size(l - 1)) begin : g_add
                    fir_add #(
                        .DATA_TYPE (DATA_TYPE),
                        .WIDTH     (WIDTH),
                        .LATENCY   (ADD_LATENCY)
                    ) u_add (
                        .sys_clk (sys_clk),
                        .a_i     (node[l-1][2*i]),
                        .b_i     (node[l-1][2*i+1]),
                        .s_o     (node[l][i])
                    );
                end else begin : g_pass
                    fir_pipe #(
                        .WIDTH (WIDTH),
                        .DEPTH (ADD_LATENCY)
                    ) u_pipe (
                        .sys_clk (sys_clk),
                        .d_i     (node[l-1][2*i]),
                        .q_o     (node[l][i])
                    );
                end
            end
        end
    endgenerate

    assign s_o = node[LEVELS][0];

endmodule

`default_nettype wire
