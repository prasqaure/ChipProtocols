module ahb_top #(
    parameter WAIT_STATES = 1
)(
    input         clk,
    input         reset,
    input  [31:0] data_top,
    input         write_top,
    input  [3:0]  beat_length,
    input         enb,
    input  [31:0] addr_top,
    input         wrap_enb,
    output [31:0] rd_data,
    output        rd_valid,
    output        busy,
    output        fifo_empty,
    output        fifo_full
);
    wire [31:0] HADDR, HWDATA, HRDATA;
    wire [2:0]  HSIZE, HBURST;
    wire [1:0]  HTRANS;
    wire        HWRITE, HREADY, HRESP;

    master_ahb u_master (
        .CLK_MASTER(clk), .RESET_MASTER(reset), .HREADY(HREADY), .HRDATA(HRDATA),
        .data_top(data_top), .write_top(write_top), .beat_length(beat_length),
        .enb(enb), .addr_top(addr_top), .wrap_enb(wrap_enb),
        .HADDR(HADDR), .HWRITE(HWRITE), .HSIZE(HSIZE), .HBURST(HBURST),
        .HTRANS(HTRANS), .HWDATA(HWDATA),
        .fifo_empty(fifo_empty), .fifo_full(fifo_full),
        .rd_data(rd_data), .rd_valid(rd_valid), .busy(busy)
    );

    slave_ahbyt #(.WAIT_STATES(WAIT_STATES)) u_slave (
        .HCLK(clk), .HRESET(reset), .HADDR(HADDR), .HWRITE(HWRITE),
        .HSIZE(HSIZE), .HBURST(HBURST), .HTRANS(HTRANS), .HWDATA(HWDATA),
        .HREADY(HREADY), .HRESP(HRESP), .HRDATA(HRDATA)
    );
endmodule
