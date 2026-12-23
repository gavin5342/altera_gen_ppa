`default_nettype none

// Pulse width counter with a read-only SPI (mode 0) interface. See README.md.
// No reset: relies on power-up state; the readback is undefined until the
// first pulse has been captured.
module pulse_cnt (
    input  wire logic sys_clk,
    input  wire logic pulse_in,
    input  wire logic cs_n,
    output logic      miso
);

    logic [1:0] pulse_sync;
    logic       pulse_q;
    logic       pulse_rise;
    logic       pulse_fall;
    logic [7:0] count;
    logic [7:0] storage;

    always_ff @(posedge sys_clk) begin
        pulse_sync <= {pulse_sync[0], pulse_in};
        pulse_q    <= pulse_sync[1];
    end

    assign pulse_rise = pulse_sync[1] & ~pulse_q;
    assign pulse_fall = ~pulse_sync[1] & pulse_q;

    // Cleared on the rise, so a pulse high for N edges is captured as N-1.
    always_ff @(posedge sys_clk) begin
        if (pulse_rise)
            count <= 8'd0;
        else if (~&count)
            count <= count + 8'd1;
    end

    // Rotating 8 times restores the value, so a read is non-destructive.
    // Captures are dropped while cs_n is low.
    always_ff @(posedge sys_clk) begin
        if (!cs_n)
            storage <= {storage[6:0], storage[7]};
        else if (pulse_fall)
            storage <= count;
    end

    // miso changes one clock-to-out after the rising edge that rotates storage;
    // the master samples it on the next rising edge.
    assign miso = cs_n ? 1'bz : storage[7];

endmodule

`default_nettype wire
