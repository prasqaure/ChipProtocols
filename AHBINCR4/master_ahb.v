
module master_ahb(
    input             CLK_MASTER,
    input             RESET_MASTER,   
    input             HREADY,
    input      [31:0] HRDATA,

    input      [31:0] data_top,       
    input             write_top,      
    input      [3:0]  beat_length,    
    input             enb,            
    input      [31:0] addr_top,      
    input             wrap_enb,

    output reg [31:0] HADDR,
    output reg        HWRITE,
    output reg [2:0]  HSIZE,
    output reg [2:0]  HBURST,
    output reg [1:0]  HTRANS,
    output reg [31:0] HWDATA,

    output            fifo_empty,
    output            fifo_full,

    output reg [31:0] rd_data,        
    output reg        rd_valid,
    output            busy
);
    localparam IDLE = 2'd0, BURST = 2'd1, LAST = 2'd2;
    localparam T_IDLE = 2'b00, T_NONSEQ = 2'b10, T_SEQ = 2'b11;

    reg [31:0] mem [0:15];            
    reg [4:0]  wr_ptr, rd_ptr;
    reg [1:0]  state, beat;
    reg        dphase;                

    wire [4:0] level = wr_ptr - rd_ptr;
    assign fifo_empty = (level == 0);
    assign fifo_full  = (level == 16);
    assign busy       = (state != IDLE);

    
    wire addr_ok = wrap_enb || (addr_top[9:0] <= 10'h3F0);
    wire start   = enb && beat_length == 4 && addr_ok && (!write_top || level >= 4);

    wire [31:0] next_addr = (HBURST == 3'b010)
                            ? {HADDR[31:4], HADDR[3:2] + 2'd1, 2'b00}
                            : HADDR + 32'd4; // Here we are adding one to each box so that we move form 0x30 to 0x34 types 

    always @(posedge CLK_MASTER) begin
        if (RESET_MASTER)
            wr_ptr <= 0;
        else if (write_top && !enb && !busy && !fifo_full) begin
            mem[wr_ptr[3:0]] <= data_top;
            wr_ptr <= wr_ptr + 1'b1;
        end
    end

    always @(posedge CLK_MASTER) begin
        if (RESET_MASTER) begin
            state <= IDLE;  beat <= 0;  dphase <= 0;  rd_ptr <= 0;
            HADDR <= 0;  HWRITE <= 0;  HSIZE <= 3'b010;  HBURST <= 0;
            HTRANS <= T_IDLE;  HWDATA <= 0;  rd_data <= 0;  rd_valid <= 0;
        end else begin
            rd_valid <= 0;
            if (HREADY && dphase && !HWRITE) begin
                rd_data  <= HRDATA;
                rd_valid <= 1;
            end
            case (state)
                IDLE: if (start) begin           
                    HADDR  <= {addr_top[31:2], 2'b00};
                    HWRITE <= write_top;
                    HBURST <= wrap_enb ? 3'b010 : 3'b011;
                    HTRANS <= T_NONSEQ;
                    beat   <= 0;
                    state  <= BURST;
                end
                BURST: if (HREADY) begin         
                    dphase <= 1;
                    if (HWRITE) begin
                        HWDATA <= mem[rd_ptr[3:0]];
                        rd_ptr <= rd_ptr + 1'b1;
                    end
                    if (beat == 2'd3) begin
                        HTRANS <= T_IDLE;
                        state  <= LAST;
                    end else begin
                        HADDR  <= next_addr;
                        HTRANS <= T_SEQ;
                        beat   <= beat + 1'b1;
                    end
                end
                LAST: if (HREADY) begin         
                    dphase <= 0;
                    state  <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
