
module uart_top(input rst,input [7:0] data_in,input wr_en,clk,rdy_clr,
                output rdy,busy,output [7:0] dout);

  wire tx_enb,rx_enb,tx_line;

  baud_rate_generator bg(clk,tx_enb,rx_enb);
  transmitter tr(clk,wr_en,tx_enb,rst,data_in,tx_line,busy);
  uart_reciever rc(clk,rst,tx_line,rdy_clr,rx_enb,rdy,dout);

endmodule
