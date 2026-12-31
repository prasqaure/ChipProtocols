`timescale 1ns/1ps

module tb;
  parameter DATA_WIDTH = 32;
  parameter ADDR_WIDTH = 4;

  reg                   aclk = 0;
  reg                   aresetn = 0;
  reg  [ADDR_WIDTH-1:0] s_axi_awaddr = 0, s_axi_araddr = 0;
  reg  [DATA_WIDTH-1:0] s_axi_wdata = 0;
  reg                   s_axi_awvalid = 0, s_axi_wvalid = 0, s_axi_bready = 0;
  reg                   s_axi_arvalid = 0, s_axi_rready = 0;
  wire                  s_axi_awready, s_axi_wready, s_axi_bvalid;
  wire                  s_axi_arready, s_axi_rvalid;
  wire [1:0]            s_axi_bresp, s_axi_rresp;
  wire [DATA_WIDTH-1:0] s_axi_rdata;

  integer i, errors = 0;
  reg [DATA_WIDTH-1:0] rd;

  axi_top_ram #(DATA_WIDTH, ADDR_WIDTH, 16) dut (.*);

  always #5 aclk = ~aclk;

  // AXI Write Task
  task axi_write(input [ADDR_WIDTH-1:0] addr,
                 input [DATA_WIDTH-1:0] data);
  begin
    // write address
    @(posedge aclk);
    s_axi_awaddr  <= addr;
    s_axi_awvalid <= 1'b1;
    wait (s_axi_awready);
    @(posedge aclk);
    s_axi_awvalid <= 1'b0;

    // write data
    s_axi_wdata  <= data;
    s_axi_wvalid <= 1'b1;
    wait (s_axi_wready);
    @(posedge aclk);
    s_axi_wvalid <= 1'b0;

    // write response
    s_axi_bready <= 1'b1;
    wait (s_axi_bvalid);
    @(posedge aclk);
    s_axi_bready <= 1'b0;

    $display("[WRITE] Addr = %0h Data = %0h", addr, data);
  end
  endtask

  // AXI Read Task
  task axi_read(input  [ADDR_WIDTH-1:0] addr,
                output [DATA_WIDTH-1:0] data);
  begin
    // read address
    @(posedge aclk);
    s_axi_araddr  <= addr;
    s_axi_arvalid <= 1'b1;
    wait (s_axi_arready);
    @(posedge aclk);
    s_axi_arvalid <= 1'b0;

    // read data
    s_axi_rready <= 1'b1;
    wait (s_axi_rvalid);
    data = s_axi_rdata;
    @(posedge aclk);
    s_axi_rready <= 1'b0;

    $display("[READ ] Addr = %0h Data = %0h", addr, data);
  end
  endtask

  task check(input [DATA_WIDTH-1:0] got, input [DATA_WIDTH-1:0] exp);
    if (got !== exp) begin
      errors = errors + 1;
      $display("  MISMATCH: got %0h, expected %0h", got, exp);
    end
  endtask

  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb);

    repeat (3) @(posedge aclk);
    aresetn <= 1'b1;

    // write all 16 locations, then read them back
    for (i = 0; i < 16; i = i + 1)
      axi_write(i, 32'hA5A50000 + i);

    for (i = 0; i < 16; i = i + 1) begin
      axi_read(i, rd);
      check(rd, 32'hA5A50000 + i);
    end

    // overwrite one location
    axi_write(4'h3, 32'hDEADBEEF);
    axi_read(4'h3, rd);
    check(rd, 32'hDEADBEEF);

    if (errors == 0) $display("TEST PASSED");
    else             $display("TEST FAILED: %0d errors", errors);
    $finish;
  end

  // watchdog so a stuck handshake does not hang the simulation
  initial begin
    #20000;
    $display("TIMEOUT");
    $finish;
  end
endmodule
