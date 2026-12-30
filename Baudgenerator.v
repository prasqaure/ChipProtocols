// One-clock-wide enable pulses: tx_enb at BAUD, rx_enb at 16 x BAUD
module baud_rate_generator #(
    parameter CLK_FREQ = 50_000_000,
    parameter BAUD     = 9600
)(
    input  wire clk,
    input  wire rst,
    output wire tx_enb,
    output wire rx_enb
);
    // Rounded divisors (5208 and 326 for 50 MHz, 9600 baud)
    localparam integer TX_DIV = (CLK_FREQ + BAUD/2) / BAUD;
    localparam integer RX_DIV = (CLK_FREQ + BAUD*8) / (BAUD*16);

    reg [$clog2(TX_DIV)-1:0] tx_counter = 0;
    reg [$clog2(RX_DIV)-1:0] rx_counter = 0;

    always @(posedge clk) begin
        if (rst || tx_counter == TX_DIV-1) tx_counter <= 0;
        else                               tx_counter <= tx_counter + 1'b1;

        if (rst || rx_counter == RX_DIV-1) rx_counter <= 0;
        else                               rx_counter <= rx_counter + 1'b1;
    end

    assign tx_enb = (tx_counter == 0);
    assign rx_enb = (rx_counter == 0);
endmodule
