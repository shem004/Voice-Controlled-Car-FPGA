module motor(
  input clk,
  input rst,
  input [2:0] mode,
  output [1:0] pwm,
  output [1:0] r_IN,
  output [1:0] l_IN
);
  reg [9:0] left_motor, right_motor, next_left_motor, next_right_motor;
  reg [1:0] right_dir, left_dir; // direction
  wire left_pwm, right_pwm;

  motor_pwm m0(clk, rst, left_motor, left_pwm);
  motor_pwm m1(clk, rst, right_motor, right_pwm);

  assign pwm = {left_pwm, right_pwm};
  assign r_IN = right_dir;
  assign l_IN = left_dir;

  parameter OFF = 2'b00;
  parameter BACKWARD = 2'b01;
  parameter FORWARD = 2'b10;

  parameter stop = 3'b000;
  parameter left = 3'b001;
  parameter right = 3'b010;
  parameter fwd = 3'b011; //move forward
  parameter bwd = 3'b100; //move backward



  always@(posedge clk, posedge rst) begin
      if(rst) begin
          left_motor <= 10'd0;
          right_motor <= 10'd0;
      end else begin
          left_motor <= next_left_motor;
          right_motor <= next_right_motor;
      end
  end

  always@(*)begin
      case(mode)
          stop : begin   // stop
              next_left_motor = 10'd0;
              next_right_motor = 10'd0;        
              left_dir = OFF; // off
              right_dir = OFF; // off
          end
          left : begin   // turn left
              next_left_motor = 10'd750;
              next_right_motor = 10'd750;
              left_dir = BACKWARD; 
              right_dir = FORWARD; 
          end
          right : begin   // turn right
              next_left_motor = 10'd750;
              next_right_motor = 10'd750;
              left_dir = FORWARD; 
              right_dir = BACKWARD; 
          end
          fwd : begin   // go forward
              next_left_motor = 10'd750;
              next_right_motor = 10'd750;
              left_dir = FORWARD; 
              right_dir = FORWARD; 
          end
          bwd : begin  // move backward
              next_left_motor = 10'd750;
              next_right_motor = 10'd750;
              left_dir = BACKWARD; 
              right_dir = BACKWARD; 
          end
      endcase
  end


endmodule

module motor_pwm (
    input clk,
    input reset,
    input [9:0] duty,
  output pmod_1 //PWM
);
    PWM_gen pwm_0 ( 
        .clk(clk), 
        .reset(reset), 
        .freq(32'd25000),
        .duty(duty), 
        .PWM(pmod_1)
    );

endmodule

//generate PWM by input frequency & duty cycle
module PWM_gen (
    input wire clk,
    input wire reset,
  input [31:0] freq,
    input [9:0] duty,
    output reg PWM
);
    wire [31:0] count_max = 100_000_000 / freq;
    wire [31:0] count_duty = count_max * duty / 1024;
    reg [31:0] count;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            count <= 0;
            PWM <= 0;
        end else if (count < count_max) begin
            count <= count + 1;
            if(count < count_duty)
                PWM <= 1;
            else
                PWM <= 0;
        end else begin
            count <= 0;
            PWM <= 0;
        end
    end
endmodule