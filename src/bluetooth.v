module bluetooth(
	input clk, 
	input rst, 
	input RxD, 
	output [7:0] RxData 
    );

	//reg [7:0] RxData;
	reg shift; 
	reg state, nextstate;
	reg [3:0] bit_ctr; 
	reg [1:0] sample_ctr; 
	reg [13:0] counter; 
	reg [9:0] Rx_shifter;
	reg rst_bit_ctr,add_bit_ctr,add_sample_ctr,rst_sample_ctr; 


	//Clock Frequency 100_000_000
	//Baud Rate = 9600
	parameter over_sample = 4; //oversampling
	parameter div_counter = 100_000_000/(9_600*over_sample);  
	parameter mid_sample = 2; // sampling point
	parameter range = 10; // 1 start, 8 serial data, 1 stop

	//STATE
	parameter IDLE = 0;
	parameter SAMPLE = 1;

	
	// always @(*) begin
	// 	RxData = Rx_shifter [8:1];
	// end
	assign RxData = Rx_shifter [8:1];

	//UART 
	always @ (posedge clk)begin 
		if (rst)begin // if reset is asserted
		//{state, bit_ctr, counter, sample_ctr} <= 4'b0000;
			state <=IDLE; 
			bit_ctr <=0; 
			counter <=0; 
			sample_ctr <=0; 
		end else begin 
			counter <= counter +1; 
			if (counter >= div_counter-1) begin // if counter reach the baud rate with sampling 
				counter <=0; 
				state <= nextstate; 
				if (shift)begin
					 Rx_shifter <= {RxD,Rx_shifter[9:1]}; 
				end if (rst_sample_ctr)begin
					sample_ctr <=0; 
				end if (add_sample_ctr)begin
					 sample_ctr <= sample_ctr +1; 
				end if (rst_bit_ctr)begin
					bit_ctr <=0; 
				end if (add_bit_ctr)begin
					bit_ctr <= bit_ctr +1; 
				end 
			end
		end
	end
	   


	always @ (posedge clk) begin 

	//{shift, rst_sample_ctr, add_sample_ctr, rst_bit_ctr, add_bit_ctr, nextstate} <= 6'b000000;
		shift <= 0; 
		rst_sample_ctr <=0; 
		add_sample_ctr <=0; 
		rst_bit_ctr <=0; 
		add_bit_ctr <=0; 
		nextstate <=IDLE;
		case (state)
			IDLE: begin 
				//Operate when RXD is low or 0
				if (RxD) begin
				    nextstate <=IDLE;   
				end else begin 
				//{rst_sample_ctr, rst_bit_ctr, nextstate} <= 3'b000;
				nextstate <=1; //jump to receiving state 
				rst_bit_ctr <=1; // trigger to clear bit counter
				rst_sample_ctr <=1;
				end
			end
			SAMPLE: begin 
				nextstate <= SAMPLE; 
				if (sample_ctr== mid_sample - 1) begin
					shift <= 1; 
				end
				    
				if (sample_ctr == over_sample - 1) begin // sample rate 3
					add_bit_ctr <=1; //count untill 9
					rst_sample_ctr <=1; //resample
					
					if (bit_ctr == range - 1) begin 
					    nextstate <= IDLE; 
					end 
					
				end else begin
					add_sample_ctr <=1; 
				end
				    
		        end
		    default: begin 
		    nextstate <=IDLE;
		    end 
		endcase
	end         
endmodule