`default_nettype none

// Simple dual-port RAM, one clock, registered read (1 clock latency).
// RAM_STYLE picks the memory resource through the Quartus ramstyle attribute:
//   "AUTO"   Quartus chooses (no attribute)
//   "M9K"    MAX 10, Cyclone IV
//   "M10K"   Cyclone V
//   "M20K"   Arria 10, Cyclone 10 GX, Stratix 10, Agilex
//   "MLAB"   LAB memory, families that have it (Cyclone V and later)
//   "logic"  registers
// The attribute value must be a literal, hence one branch per style.
// no_rw_check: the read data is don't-care when reading the address being
// written, so Quartus adds no bypass logic.
module fir_ram #(
    parameter int WIDTH     = 8,
    parameter int DEPTH     = 16,
    parameter     RAM_STYLE = "AUTO",
    // Derived (Quartus Lite has no localparam here); leave at the default.
    parameter  int AW       = (DEPTH > 1) ? $clog2(DEPTH) : 1
) (
    input  wire logic             sys_clk,
    input  wire logic             we_i,
    input  wire logic [AW-1:0]    waddr_i,
    input  wire logic [WIDTH-1:0] wdata_i,
    input  wire logic [AW-1:0]    raddr_i,
    output logic      [WIDTH-1:0] rdata_o
);

    generate
        if (RAM_STYLE == "M9K") begin : g_m9k
            (* ramstyle = "M9K, no_rw_check" *) logic [WIDTH-1:0] mem [0:DEPTH-1];
            always_ff @(posedge sys_clk) begin
                if (we_i) mem[waddr_i] <= wdata_i;
                rdata_o <= mem[raddr_i];
            end
        end else if (RAM_STYLE == "M10K") begin : g_m10k
            (* ramstyle = "M10K, no_rw_check" *) logic [WIDTH-1:0] mem [0:DEPTH-1];
            always_ff @(posedge sys_clk) begin
                if (we_i) mem[waddr_i] <= wdata_i;
                rdata_o <= mem[raddr_i];
            end
        end else if (RAM_STYLE == "M20K") begin : g_m20k
            (* ramstyle = "M20K, no_rw_check" *) logic [WIDTH-1:0] mem [0:DEPTH-1];
            always_ff @(posedge sys_clk) begin
                if (we_i) mem[waddr_i] <= wdata_i;
                rdata_o <= mem[raddr_i];
            end
        end else if (RAM_STYLE == "MLAB") begin : g_mlab
            (* ramstyle = "MLAB, no_rw_check" *) logic [WIDTH-1:0] mem [0:DEPTH-1];
            always_ff @(posedge sys_clk) begin
                if (we_i) mem[waddr_i] <= wdata_i;
                rdata_o <= mem[raddr_i];
            end
        end else if (RAM_STYLE == "logic") begin : g_logic
            (* ramstyle = "logic" *) logic [WIDTH-1:0] mem [0:DEPTH-1];
            always_ff @(posedge sys_clk) begin
                if (we_i) mem[waddr_i] <= wdata_i;
                rdata_o <= mem[raddr_i];
            end
        end else if (RAM_STYLE == "AUTO") begin : g_auto
            (* ramstyle = "no_rw_check" *) logic [WIDTH-1:0] mem [0:DEPTH-1];
            always_ff @(posedge sys_clk) begin
                if (we_i) mem[waddr_i] <= wdata_i;
                rdata_o <= mem[raddr_i];
            end
        end else begin : g_bad_ram_style
            // Quartus Lite has no elaboration $error: fail on a missing module.
            fir_ram_unsupported_ram_style u_error ();
        end
    endgenerate

endmodule

`default_nettype wire
