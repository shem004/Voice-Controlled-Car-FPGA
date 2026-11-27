module SevenSegment(
  input wire [15:0] RxNum,
  input wire rst,
  input wire clk,
  output reg [6:0] display,
  output reg [3:0] an
  );

//refreshing every counted number
reg [19:0]refresh_counter;
wire [1:0] S; // for mux selection
always @(posedge clk) begin
	refresh_counter <= refresh_counter + 1;
end
assign S = refresh_counter[19:18]; 
reg [3:0] ssd;

always@(*) begin
	case (S)
	2'b00 : an = 4'b1110;
	2'b01 : an = 4'b1101;
	2'b10 : an = 4'b1011;
	2'b11 : an = 4'b0111;
		default : an = 4'b0111;
	endcase
end

  always @ (*) begin
      if (an == 4'b1110) begin
          ssd = RxNum[7:4];
      end else if (an == 4'b1101) begin
          ssd = RxNum[11:8];
      end else if (an == 4'b1011) begin
          ssd = RxNum[15:12];
      end else if (an == 4'b0111) begin
          ssd = RxNum[3:0];
      end else begin
          ssd = RxNum[3:0];
      end
  end

  always @ (*) begin
    case (ssd)
    0 : display = 7'b1000000; 
    1 : display = 7'b1111001;                                                  
    2 : display = 7'b0100100;                                                 
    3 : display = 7'b0110000;                                             
    4 : display = 7'b0011001;                                              
    5 : display = 7'b0010010;                                                 
    6 : display = 7'b0000010;   
    7 : display = 7'b1111000;   
    8 : display = 7'b0000000;  
    9 : display = 7'b0010000; 
    10 : display = 7'b0111111; 
    11 : display = 7'b1111111; 
    default : display = 7'b1111111;
    endcase
  end

endmodule