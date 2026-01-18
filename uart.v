module uart (
	input  wire 	  clk,
	input  wire       rst,
	output reg        tx,
	input  wire [7:0] tx_data,
	input  wire		  rx,
	output reg  [7:0] rx_data
);

parameter CLK_HZ = 50_000_000;
parameter BAUDRATE = 9600;

localparam TACTS_PER_BIT = CLK_HZ/BAUDRATE;
localparam PAYLOAD_SIZE = 8;

localparam RX_START = 0;
localparam RX_STOP = 1;
localparam RX_IDLE = 2;

localparam TX_IDLE = 3;
localparam TX_END = 4;
localparam TX_TRANS = 5;

localparam STOP_BIT = 1'b1;
localparam START_BIT = 1'b0;
localparam IDLE_BIT = 1'b1;

reg [1:0] current_tx_state;
reg [3:0] tx_bit_index;

reg [PAYLOAD_SIZE-1:0] received_data;
reg [1:0] current_rx_state;
reg [15:0] count_clk;
reg [3:0] bit_index;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        current_rx_state <= RX_IDLE;
        count_clk <= 0;
        bit_index <= 0;
        rx_data <= 0;
    end else begin
        case (current_rx_state)
            RX_IDLE: begin
				if (count_clk == TACTS_PER_BIT/2) begin
                	if (rx == START_BIT) begin
                    	current_rx_state <= RX_START;
                    	count_clk <= 0;
                    	bit_index <= 0;
                	end
				end
            end
            RX_START: begin
                if (count_clk == TACTS_PER_BIT/2) begin
                    count_clk <= 0;
                    received_data[bit_index] <= rx;
                    if (bit_index == PAYLOAD_SIZE-1)
                        current_rx_state <= RX_STOP;
                    else
                        bit_index <= bit_index + 1;
                end else begin
                    count_clk <= count_clk + 1;
                end
            end
            RX_STOP: begin
                if (count_clk == TACTS_PER_BIT-1) begin
                    rx_data <= received_data;
                    current_rx_state <= RX_IDLE;
                    count_clk <= 0;
                end else begin
                    count_clk <= count_clk + 1;
                end
            end
        endcase
    end
end


always @ (posedge clk or posedge rst) begin
	if (rst) begin
		tx <= 0;
		current_tx_state <= TX_IDLE;
		count_clk <= 0;
		tx_bit_index <= 0;
	end else begin
	case (current_tx_state)
	TX_IDLE: begin
		if (count_clk == TACTS_PER_BIT-1) begin
			tx <= START_BIT;
			current_tx_state <= TX_TRANS;
		end else begin
			count_clk <= count_clk + 1;
		end
	end
	TX_TRANS: begin
		if (count_clk == TACTS_PER_BIT-1) begin
			if (tx_bit_index == PAYLOAD_SIZE-1) begin
				current_tx_state <= TX_END;
			end else begin
				tx <= tx_data[tx_bit_index];
				tx_bit_index <= tx_bit_index + 1;
			end
		end else begin
			count_clk <= count_clk + 1;
		end
	end
	TX_END: begin
		if (count_clk == TACTS_PER_BIT-1) begin
			tx <= STOP_BIT;
		end else begin
			count_clk <= count_clk + 1;
		end
	end
	endcase
	end

end

endmodule
