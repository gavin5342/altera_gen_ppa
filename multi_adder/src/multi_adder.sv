`default_nettype none

// Chain of NUM_ADDERS registered WIDTH-bit adders summing the most recent input
// vectors; outputs the MSB of the last NUM_OUTPUTS adders. See README.md.
// No reset: datapath only, outputs are valid NUM_ADDERS + 1 clocks after the
// inputs start toggling.
module multi_adder #(
    parameter int WIDTH      = 8,
    parameter int NUM_ADDERS  = 4,
    parameter int NUM_OUTPUTS = NUM_ADDERS,
    parameter int PIPE_INTERVAL = 0
) (
    input  wire logic                  sys_clk,
    input  wire logic [WIDTH-1:0]      data_i,
    output logic      [NUM_OUTPUTS-1:0] msb_o
);

    logic [WIDTH-1:0]                  data_q;
    logic [NUM_ADDERS-1:0][WIDTH-1:0]  sum_q;
    // Input of adder k+1: sum_q[k], or sum_q[k] delayed one clock after every
    // PIPE_INTERVAL-th adder.
    logic [NUM_ADDERS-1:0][WIDTH-1:0]  link;
    logic [NUM_ADDERS-1:0][WIDTH-1:0]  pipe_q;
    localparam int PIPE_EVERY = (PIPE_INTERVAL > 0) ? PIPE_INTERVAL : NUM_ADDERS + 1;

    always_ff @(posedge sys_clk) begin
        data_q <= data_i;
    end

    // Transposed form: every adder adds the newest vector (straight from the
    // pins) to the previous adder's registered sum, so
    // sum_q[k] = V(n) + V(n-1) + ... + V(n-k-1) with only V(n-1) stored.
    // Registering data_i first would cost WIDTH LEs and not fit the 5M40Z.
    always_ff @(posedge sys_clk) begin
        sum_q[0] <= data_i + data_q;
        for (int k = 1; k < NUM_ADDERS; k++)
            sum_q[k] <= link[k-1] + data_i;
    end

    // Registers with no logic between segments of PIPE_INTERVAL adders, which
    // the Fitter can place anywhere along the route to the next segment.
    // Synthesis removes the pipe_q words that link[] does not use.
    always_ff @(posedge sys_clk) begin
        pipe_q <= sum_q;
    end

    always_comb begin
        for (int k = 0; k < NUM_ADDERS; k++)
            link[k] = ((k + 1) % PIPE_EVERY == 0) ? pipe_q[k] : sum_q[k];
    end

    // Every adder feeds the next, so driving pins from only the last adders
    // still keeps all of them; this saves pins on large devices.
    always_comb begin
        for (int j = 0; j < NUM_OUTPUTS; j++)
            msb_o[j] = sum_q[NUM_ADDERS-NUM_OUTPUTS+j][WIDTH-1];
    end

endmodule

`default_nettype wire
