`default_nettype none

module pulse_cnt_tb #(
    parameter int WIDTH        = 15,
    parameter int NUM_CHANNELS = 1
);

    localparam time CLK_PERIOD = 20ns;
    localparam time DRIVE_SKEW = 5ns;
    localparam int  MAX_COUNT  = 2**WIDTH - 1;

    typedef logic [WIDTH-1:0] value_t;
    typedef int               lengths_t [NUM_CHANNELS];
    typedef value_t           values_t  [NUM_CHANNELS];

    logic                    sys_clk  = 1'b0;
    logic [NUM_CHANNELS-1:0] pulse_in = '0;
    logic                    cs_n     = 1'b1;
    wire  [NUM_CHANNELS-1:0] miso;
    int                      errors   = 0;

    always #(CLK_PERIOD / 2) sys_clk = ~sys_clk;

    pulse_cnt #(
        .WIDTH        (WIDTH),
        .NUM_CHANNELS (NUM_CHANNELS)
    ) dut (
        .sys_clk  (sys_clk),
        .pulse_in (pulse_in),
        .cs_n     (cs_n),
        .miso     (miso)
    );

    // Channel c gets n + c cycles, so a crossed or shared channel reads wrong.
    function automatic lengths_t staggered(input int n);
        lengths_t len;
        foreach (len[c]) len[c] = n + c;
        return len;
    endfunction

    function automatic values_t readings(input lengths_t len);
        values_t val;
        foreach (val[c]) val[c] = (len[c] - 1 > MAX_COUNT) ? value_t'(MAX_COUNT) : value_t'(len[c] - 1);
        return val;
    endfunction

    // All pulses rise DRIVE_SKEW after the same rising edge; channel c falls
    // DRIVE_SKEW after its len[c]-th following edge, so it is sampled high on
    // exactly len[c] rising edges.
    task automatic drive_pulses(input lengths_t len);
        int longest = 0;
        foreach (len[c]) if (len[c] > longest) longest = len[c];
        @(posedge sys_clk);
        #DRIVE_SKEW pulse_in = '1;
        for (int t = 1; t <= longest; t++) begin
            @(posedge sys_clk);
            #DRIVE_SKEW;
            foreach (len[c]) if (len[c] == t) pulse_in[c] = 1'b0;
        end
    endtask

    // Synchronizer, edge detect and capture take 3 edges after pulse_in falls.
    task automatic wait_capture();
        repeat (4) @(posedge sys_clk);
    endtask

    // SPI mode 0 master reading every channel in parallel: assert cs_n on a
    // falling edge, sample on the next WIDTH rising edges, deassert on the
    // following falling edge.
    task automatic spi_read(output values_t val);
        @(negedge sys_clk) cs_n = 1'b0;
        for (int i = WIDTH - 1; i >= 0; i--) begin
            @(posedge sys_clk);
            foreach (val[c]) val[c][i] = miso[c];
        end
        @(negedge sys_clk) cs_n = 1'b1;
    endtask

    task automatic check_read(input values_t expected, input string what);
        values_t val;
        spi_read(val);
        foreach (val[c]) begin
            if (val[c] !== expected[c]) begin
                $error("%s ch%0d: read %0d (0x%0h), expected %0d", what, c, val[c], val[c], expected[c]);
                errors++;
            end
        end
        $display("%s: checked %0d channel(s), ch0 read %0d", what, NUM_CHANNELS, val[0]);
    endtask

    task automatic check_miso_released(input string what);
        #1;
        if (miso !== {NUM_CHANNELS{1'bz}}) begin
            $error("%s: miso is %b while cs_n is high, expected all z", what, miso);
            errors++;
        end
    endtask

    initial begin
        // Saturation is tested just below, at and above MAX_COUNT + 1 cycles.
        static int lengths[] = '{1, 2, 3, 10, 100, 255, 256, 257,
                                 MAX_COUNT, MAX_COUNT + 1, MAX_COUNT + 2,
                                 MAX_COUNT + 145};
        lengths_t len;

        $display("pulse_cnt_tb: WIDTH=%0d NUM_CHANNELS=%0d", WIDTH, NUM_CHANNELS);
        repeat (5) @(posedge sys_clk);
        check_miso_released("idle");

        foreach (lengths[i]) begin
            len = staggered(lengths[i]);
            drive_pulses(len);
            wait_capture();
            check_read(readings(len), $sformatf("N=%0d", lengths[i]));
            check_read(readings(len), $sformatf("N=%0d repeat read", lengths[i]));
            check_miso_released($sformatf("N=%0d after read", lengths[i]));
        end

        // A pulse whose falling edge is detected while cs_n is low is dropped.
        len = staggered(20);
        drive_pulses(len);
        wait_capture();
        check_read(readings(len), "before dropped pulse");
        @(posedge sys_clk);
        #DRIVE_SKEW pulse_in = '1;
        repeat (30) @(posedge sys_clk);
        fork
            check_read(readings(len), "pulse ending during read");
            begin
                repeat (3) @(posedge sys_clk);
                #DRIVE_SKEW pulse_in = '0;
            end
        join
        wait_capture();
        check_read(readings(len), "after dropped pulse");

        // Normal capture resumes after the read.
        len = staggered(42);
        drive_pulses(len);
        wait_capture();
        check_read(readings(len), "capture after dropped pulse");

        if (errors == 0)
            $display("TEST PASSED");
        else
            $display("TEST FAILED: %0d error(s)", errors);
        $finish;
    end

endmodule

`default_nettype wire
