`default_nettype none

module pulse_cnt_tb #(
    parameter int WIDTH = 15
);

    localparam time CLK_PERIOD = 20ns;
    localparam time DRIVE_SKEW = 5ns;
    localparam int  MAX_COUNT  = 2**WIDTH - 1;

    logic sys_clk  = 1'b0;
    logic pulse_in = 1'b0;
    logic cs_n     = 1'b1;
    wire  miso;
    int   errors   = 0;

    always #(CLK_PERIOD / 2) sys_clk = ~sys_clk;

    pulse_cnt #(
        .WIDTH (WIDTH)
    ) dut (
        .sys_clk  (sys_clk),
        .pulse_in (pulse_in),
        .cs_n     (cs_n),
        .miso     (miso)
    );

    // pulse_in changes DRIVE_SKEW after a rising edge, so it is sampled high
    // on exactly n rising edges.
    task automatic drive_pulse(input int n);
        @(posedge sys_clk);
        #DRIVE_SKEW pulse_in = 1'b1;
        repeat (n) @(posedge sys_clk);
        #DRIVE_SKEW pulse_in = 1'b0;
    endtask

    // Synchronizer, edge detect and capture take 3 edges after pulse_in falls.
    task automatic wait_capture();
        repeat (4) @(posedge sys_clk);
    endtask

    // SPI mode 0 master: assert cs_n on a falling edge, sample on the next
    // WIDTH rising edges, deassert on the following falling edge.
    task automatic spi_read(output logic [WIDTH-1:0] value);
        @(negedge sys_clk) cs_n = 1'b0;
        for (int i = WIDTH - 1; i >= 0; i--) begin
            @(posedge sys_clk) value[i] = miso;
        end
        @(negedge sys_clk) cs_n = 1'b1;
    endtask

    task automatic check_read(input logic [WIDTH-1:0] expected, input string what);
        logic [WIDTH-1:0] value;
        spi_read(value);
        if (value !== expected) begin
            $error("%s: read %0d (0x%0h), expected %0d", what, value, value, expected);
            errors++;
        end else begin
            $display("%s: read %0d OK", what, value);
        end
    endtask

    task automatic check_miso_released(input string what);
        #1;
        if (miso !== 1'bz) begin
            $error("%s: miso is %b while cs_n is high, expected z", what, miso);
            errors++;
        end
    endtask

    initial begin
        // Saturation is tested just below, at and above MAX_COUNT + 1 cycles.
        static int        lengths[] = '{1, 2, 3, 10, 100, 255, 256, 257,
                                        MAX_COUNT, MAX_COUNT + 1, MAX_COUNT + 2,
                                        MAX_COUNT + 145};
        logic [WIDTH-1:0] expected;

        $display("pulse_cnt_tb: WIDTH=%0d", WIDTH);
        repeat (5) @(posedge sys_clk);
        check_miso_released("idle");

        foreach (lengths[i]) begin
            expected = (lengths[i] - 1 > MAX_COUNT) ? WIDTH'(MAX_COUNT) : WIDTH'(lengths[i] - 1);
            drive_pulse(lengths[i]);
            wait_capture();
            check_read(expected, $sformatf("N=%0d", lengths[i]));
            check_read(expected, $sformatf("N=%0d repeat read", lengths[i]));
            check_miso_released($sformatf("N=%0d after read", lengths[i]));
        end

        // A pulse whose falling edge is detected while cs_n is low is dropped.
        drive_pulse(20);
        wait_capture();
        check_read(WIDTH'(19), "before dropped pulse");
        @(posedge sys_clk);
        #DRIVE_SKEW pulse_in = 1'b1;
        repeat (30) @(posedge sys_clk);
        fork
            check_read(WIDTH'(19), "pulse ending during read");
            begin
                repeat (3) @(posedge sys_clk);
                #DRIVE_SKEW pulse_in = 1'b0;
            end
        join
        wait_capture();
        check_read(WIDTH'(19), "after dropped pulse");

        // Normal capture resumes after the read.
        drive_pulse(42);
        wait_capture();
        check_read(WIDTH'(41), "capture after dropped pulse");

        if (errors == 0)
            $display("TEST PASSED");
        else
            $display("TEST FAILED: %0d error(s)", errors);
        $finish;
    end

endmodule

`default_nettype wire
