`timescale 1ns/1ns
module ahb_tb;
    parameter WAIT_STATES = 1;

    reg         clk = 0, reset = 1, write_top = 0, enb = 0, wrap_enb = 0;
    reg  [3:0]  beat_length = 4;
    reg  [31:0] data_top = 0, addr_top = 0;
    wire [31:0] rd_data;
    wire        rd_valid, busy, fifo_empty, fifo_full;

    reg [31:0] expected [0:3];
    integer    n = 0, errors = 0, i;

    ahb_top #(.WAIT_STATES(WAIT_STATES)) dut (
        clk, reset, data_top, write_top, beat_length, enb, addr_top, wrap_enb,
        rd_data, rd_valid, busy, fifo_empty, fifo_full);

    always #5 clk = ~clk;

    // print every accepted address phase
    always @(posedge clk)
        if (!reset && dut.HREADY && dut.HTRANS[1])
            $display("%s %s HADDR=%h HBURST=%b",
                     dut.HWRITE ? "WRITE" : "READ ",
                     dut.HTRANS == 2'b10 ? "NONSEQ" : "SEQ   ",
                     dut.HADDR, dut.HBURST);

    always @(negedge clk)
        if (rd_valid) begin
            if (rd_data !== expected[n]) begin
                errors = errors + 1;
                $display("FAIL beat %0d: got %h, expected %h", n, rd_data, expected[n]);
            end else
                $display("PASS beat %0d: %h", n, rd_data);
            n = n + 1;
        end

    task start_burst(input wr, input [31:0] addr, input wrap);
        begin
            @(negedge clk); write_top = wr; addr_top = addr; wrap_enb = wrap; enb = 1;
            @(negedge clk); enb = 0; write_top = 0;
            wait (!busy);
            @(negedge clk);
        end
    endtask

    task write_then_read(input [31:0] addr, input wrap);
        begin
            for (i = 0; i < 4; i = i + 1) begin
                @(negedge clk); write_top = 1; data_top = $random; expected[i] = data_top;
            end
            @(negedge clk); write_top = 0;
            start_burst(1, addr, wrap);
            n = 0;
            start_burst(0, addr, wrap);
            if (n != 4) begin
                errors = errors + 1;
                $display("FAIL: %0d read beats", n);
            end
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        reset = 0;
        write_then_read(32'h10, 0);   // INCR4
        write_then_read(32'h40, 0);   // INCR4
        write_then_read(32'h38, 1);   // WRAP4: 38, 3C, 30, 34
        $display("Done, errors = %0d", errors);
        $finish;
    end

    initial begin
        #10000;
        $display("TIMEOUT");
        $finish;
    end
endmodule
