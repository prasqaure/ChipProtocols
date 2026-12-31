
module ram_design #(parameter data_width = 32,
                    parameter addr_width = 4,
                    parameter depth      = 16)(
  input                     clk,
  input                     resetn,
  input                     we,
  input  [addr_width-1:0]   addr,
  input  [data_width-1:0]   wdata,
  output [data_width-1:0]   rdata
);
  reg [data_width-1:0] mem [0:depth-1];
  integer i;

  always @(posedge clk) begin
    if (!resetn)
      for (i = 0; i < depth; i = i + 1) mem[i] <= {data_width{1'b0}};
    else if (we)
      mem[addr] <= wdata;
  end

  assign rdata = mem[addr];
endmodule


// AXI4-Lite slave wrapped around the RAM
module axi_top_ram #(parameter data_width = 32,
                     parameter addr_width = 4,
                     parameter depth      = 16)(
  input                          aclk,
  input                          aresetn,

  // write address channel
  input      [addr_width-1:0]    s_axi_awaddr,
  input                          s_axi_awvalid,
  output reg                     s_axi_awready,

  // write data channel
  input      [data_width-1:0]    s_axi_wdata,
  input                          s_axi_wvalid,
  output reg                     s_axi_wready,

  // write response channel
  output reg [1:0]               s_axi_bresp,
  output reg                     s_axi_bvalid,
  input                          s_axi_bready,

  // read address channel
  input      [addr_width-1:0]    s_axi_araddr,
  input                          s_axi_arvalid,
  output reg                     s_axi_arready,

  // read data channel
  output reg [data_width-1:0]    s_axi_rdata,
  output reg [1:0]               s_axi_rresp,
  output reg                     s_axi_rvalid,
  input                          s_axi_rready
);

  localparam resp_okay = 2'b00;

  // state machine parameters
  localparam idle = 2'b00, write = 2'b01, read = 2'b10, resp = 2'b11;

  reg [1:0]              write_state, read_state;
  reg [addr_width-1:0]   write_addr_reg, read_addr_reg;

  // RAM interface
  reg                    ram_write_enable;
  reg  [data_width-1:0]  ram_write_data;
  wire [data_width-1:0]  ram_rdata;
  // one driver for the address: write has priority
  wire [addr_width-1:0]  ram_addr = ram_write_enable ? write_addr_reg : read_addr_reg;

  ram_design #(data_width, addr_width, depth) ram (
    aclk, aresetn, ram_write_enable, ram_addr, ram_write_data, ram_rdata);

  
  always @(posedge aclk) begin
    if (!aresetn) begin
      write_state      <= idle;
      s_axi_awready    <= 1'b0;
      s_axi_wready     <= 1'b0;
      s_axi_bvalid     <= 1'b0;
      s_axi_bresp      <= resp_okay;
      write_addr_reg   <= {addr_width{1'b0}};
      ram_write_data   <= {data_width{1'b0}};
      ram_write_enable <= 1'b0;
    end else begin
      ram_write_enable <= 1'b0;          // one-cycle pulse
      case (write_state)
        idle: begin
          s_axi_awready <= 1'b1;
          if (s_axi_awvalid && s_axi_awready) begin
            write_addr_reg <= s_axi_awaddr;
            s_axi_awready  <= 1'b0;
            s_axi_wready   <= 1'b1;
            write_state    <= write;
          end
        end
        write: if (s_axi_wvalid && s_axi_wready) begin
          ram_write_data   <= s_axi_wdata;
          ram_write_enable <= 1'b1;
          s_axi_wready     <= 1'b0;
          s_axi_bvalid     <= 1'b1;
          s_axi_bresp      <= resp_okay;
          write_state      <= resp;
        end
        resp: if (s_axi_bvalid && s_axi_bready) begin
          s_axi_bvalid <= 1'b0;
          write_state  <= idle;
        end
        default: write_state <= idle;
      endcase
    end
  end

 
  always @(posedge aclk) begin
    if (!aresetn) begin
      read_state    <= idle;
      s_axi_arready <= 1'b0;
      s_axi_rvalid  <= 1'b0;
      s_axi_rresp   <= resp_okay;
      s_axi_rdata   <= {data_width{1'b0}};
      read_addr_reg <= {addr_width{1'b0}};
    end else begin
      case (read_state)
        idle: begin
          s_axi_arready <= 1'b1;
          if (s_axi_arvalid && s_axi_arready) begin
            read_addr_reg <= s_axi_araddr;
            s_axi_arready <= 1'b0;
            read_state    <= read;
          end
        end
        read: if (!ram_write_enable) begin   
          s_axi_rdata  <= ram_rdata;
          s_axi_rresp  <= resp_okay;
          s_axi_rvalid <= 1'b1;
          read_state   <= resp;
        end
        resp: if (s_axi_rvalid && s_axi_rready) begin
          s_axi_rvalid <= 1'b0;
          read_state   <= idle;
        end
        default: read_state <= idle;
      endcase
    end
  end
endmodule
