// AHB-Lite memory slave (256 words, 32-bit access only)
module slave_ahbyt #(
    parameter WAIT_STATES = 1
)(
    input             HCLK,
    input             HRESET,
    input      [31:0] HADDR,
    input             HWRITE,
    input      [2:0]  HSIZE,
    input      [2:0]  HBURST,
    input      [1:0]  HTRANS,
    input      [31:0] HWDATA,
    output            HREADY,
    output            HRESP,
    output     [31:0] HRDATA
);
    reg [31:0] mem [0:255];
    reg [7:0]  addr_internal;
    reg        hwrite_internal, active;
    integer    wait_cnt;

    assign HREADY = !active || wait_cnt == 0;
    assign HRESP  = 1'b0;                        // always OKAY
    assign HRDATA = mem[addr_internal];

    always @(posedge HCLK) begin
        if (HRESET) begin
            active <= 0;  hwrite_internal <= 0;  addr_internal <= 0;  wait_cnt <= 0;
        end else if (HREADY) begin
            if (active && hwrite_internal) mem[addr_internal] <= HWDATA;
            active <= HTRANS[1];                 // NONSEQ or SEQ
            if (HTRANS[1]) begin
                addr_internal   <= HADDR[9:2];
                hwrite_internal <= HWRITE;
                wait_cnt        <= WAIT_STATES;
            end
        end else
            wait_cnt <= wait_cnt - 1;
    end
endmodule
