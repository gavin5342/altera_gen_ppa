`default_nettype none

// Assembles a FIELD_W-bit field presented over NUM_CLOCKS clocks, PORT_W bits
// per clock, most significant chunk first: field_o is the low FIELD_W bits of
// the last NUM_CLOCKS chunks, the current one included. With NUM_CLOCKS = 1
// it is a wire. No reset: the field is only used when its write enable is set.
module fir_deser #(
    parameter int FIELD_W    = 8,
    parameter int NUM_CLOCKS = 1,
    // Derived; leave at the default.
    parameter int PORT_W     = (FIELD_W + NUM_CLOCKS - 1) / NUM_CLOCKS
) (
    input  wire logic               sys_clk,
    input  wire logic [PORT_W-1:0]  in_i,
    output logic      [FIELD_W-1:0] field_o
);

    generate
        if (NUM_CLOCKS == 1) begin : g_wire
            assign field_o = FIELD_W'(in_i);
        end else begin : g_shift
            logic [PORT_W*(NUM_CLOCKS-1)-1:0] sr_q;

            if (NUM_CLOCKS == 2) begin : g_one
                always_ff @(posedge sys_clk) begin
                    sr_q <= in_i;
                end
            end else begin : g_many
                always_ff @(posedge sys_clk) begin
                    sr_q <= {sr_q[PORT_W*(NUM_CLOCKS-2)-1:0], in_i};
                end
            end

            assign field_o = FIELD_W'({sr_q, in_i});
        end
    endgenerate

endmodule

`default_nettype wire
