`default_nettype none

module multi_adder_tb #(
    parameter int WIDTH      = 8,
    parameter int NUM_ADDERS  = 4,
    parameter int NUM_OUTPUTS = NUM_ADDERS,
    parameter int PIPE_INTERVAL = 0
);

    localparam time CLK_PERIOD = 20ns;
    localparam time DRIVE_SKEW = 5ns;
    localparam int  NUM_VECTORS = 2000;
    localparam int  PIPE_EVERY  = (PIPE_INTERVAL > 0) ? PIPE_INTERVAL : NUM_ADDERS + 1;

    logic                  sys_clk = 1'b0;
    logic [WIDTH-1:0]      data_i  = '0;
    logic [NUM_OUTPUTS-1:0] msb_o;
    int                    errors  = 0;
    int                    checks  = 0;

    // Values of data_i sampled at each rising edge, newest first.
    logic [WIDTH-1:0]      sampled[$];

    always #(CLK_PERIOD / 2) sys_clk = ~sys_clk;

    multi_adder #(
        .WIDTH      (WIDTH),
        .NUM_ADDERS  (NUM_ADDERS),
        .NUM_OUTPUTS (NUM_OUTPUTS),
        .PIPE_INTERVAL (PIPE_INTERVAL)
    ) dut (
        .sys_clk (sys_clk),
        .data_i  (data_i),
        .msb_o   (msb_o)
    );

    // Adder i adds the newest vector to adder i-1's sum from 1 clock ago, or
    // from 2 clocks ago when a pipeline register sits between them. So the
    // newest vector added by adder j reaches adder k offset(k, j) clocks later.
    function automatic int offset(int k, int j);
        offset = 0;
        for (int i = j + 1; i <= k; i++)
            offset += (i % PIPE_EVERY == 0) ? 2 : 1;
    endfunction

    localparam int HISTORY = offset(NUM_ADDERS - 1, 0) + 2;

    // After the rising edge that samples sampled[0], adder k holds
    // sampled[offset(k, 0) + 1] plus sampled[offset(k, j)] for j = 0 .. k
    // (sampled[0] .. sampled[k+1] without pipeline registers); msb_o carries
    // the last NUM_OUTPUTS of them.
    function automatic logic [NUM_OUTPUTS-1:0] expected_msbs();
        logic [WIDTH-1:0] sum;
        logic [NUM_ADDERS-1:0] msbs;
        for (int k = 0; k < NUM_ADDERS; k++) begin
            sum = sampled[offset(k, 0) + 1];
            for (int j = 0; j <= k; j++)
                sum = sum + sampled[offset(k, j)];
            msbs[k] = sum[WIDTH-1];
        end
        return msbs[NUM_ADDERS-1 -: NUM_OUTPUTS];
    endfunction

    task automatic clock_and_check(input logic [WIDTH-1:0] value);
        logic [NUM_OUTPUTS-1:0] expected;
        @(posedge sys_clk);
        sampled.push_front(data_i);
        if (sampled.size() > HISTORY) void'(sampled.pop_back());
        #DRIVE_SKEW;
        if (sampled.size() == HISTORY) begin
            expected = expected_msbs();
            checks++;
            if (msb_o !== expected) begin
                if (errors < 10)
                    $error("msb_o = %b, expected %b", msb_o, expected);
                errors++;
            end
        end
        data_i = value;
    endtask

    initial begin
        $display("multi_adder_tb: WIDTH=%0d NUM_ADDERS=%0d NUM_OUTPUTS=%0d PIPE_INTERVAL=%0d",
                 WIDTH, NUM_ADDERS, NUM_OUTPUTS, PIPE_INTERVAL);

        // Directed: all zeros, all ones (overflow wraps), then alternating.
        repeat (HISTORY + 4) clock_and_check('0);
        repeat (HISTORY + 4) clock_and_check('1);
        for (int i = 0; i < 2 * HISTORY + 4; i++)
            clock_and_check(i[0] ? '1 : '0);

        repeat (NUM_VECTORS) clock_and_check(WIDTH'($urandom()));

        if (errors == 0 && checks > NUM_VECTORS)
            $display("TEST PASSED (%0d checks)", checks);
        else
            $display("TEST FAILED: %0d error(s) in %0d checks", errors, checks);
        $finish;
    end

endmodule

`default_nettype wire
