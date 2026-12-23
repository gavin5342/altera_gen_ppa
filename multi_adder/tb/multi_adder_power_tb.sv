`default_nettype none

// Power stimulus for the gate-level (post-fit) multi_adder netlist: drives
// uniformly random data_i at CLK_PERIOD_PS for NUM_CYCLES clocks, while the
// simulator records every node to a VCD. No checking: functional correctness
// is covered by multi_adder_tb, and at Fmax data_i may miss the capturing edge
// (its input path is a false path), which still gives the adders random data.
//
// The clock starts after SETTLE_PS so that the netlist's initial X values
// (registers start at 0 with vsim +initreg+0, but routing and carry chains
// start at X) settle before the first edge; otherwise a long carry chain can
// still be X at the first edge at Fmax, and the X then ripples down the adder
// chain for NUM_ADDERS clocks. The power analysis window starts at SETTLE_PS.
module multi_adder_power_tb #(
    parameter int WIDTH         = 8,
    parameter int NUM_ADDERS    = 4,
    parameter int NUM_OUTPUTS   = NUM_ADDERS,
    parameter int CLK_PERIOD_PS = 20000,
    parameter int NUM_CYCLES    = 1000,
    parameter int SETTLE_PS     = 100000
);

    localparam realtime HALF_PERIOD = CLK_PERIOD_PS * 0.5ps;

    logic                   sys_clk = 1'b0;
    logic [WIDTH-1:0]       data_i  = '0;
    wire  [NUM_OUTPUTS-1:0] msb_o;

    initial begin
        #(SETTLE_PS * 1ps);
        forever #(HALF_PERIOD) sys_clk = ~sys_clk;
    end

    multi_adder dut (
        .sys_clk (sys_clk),
        .data_i  (data_i),
        .msb_o   (msb_o)
    );

    initial begin
        $display("multi_adder_power_tb: WIDTH=%0d NUM_ADDERS=%0d NUM_OUTPUTS=%0d CLK_PERIOD_PS=%0d NUM_CYCLES=%0d",
                 WIDTH, NUM_ADDERS, NUM_OUTPUTS, CLK_PERIOD_PS, NUM_CYCLES);
        // data_i changes on the falling edge, half a period from either
        // capturing edge, like data launched by an upstream register.
        repeat (NUM_CYCLES) begin
            @(negedge sys_clk);
            data_i = WIDTH'($urandom());
        end
        @(negedge sys_clk);
        $finish;
    end

endmodule

`default_nettype wire
