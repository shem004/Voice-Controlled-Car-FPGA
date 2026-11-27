module Team_5(
    clk,rst, echo, RxD,
     trig,IN1,IN2,IN3, IN4,left_pwm,right_pwm, LED,an, DISPLAY);
    input clk, rst, echo, RxD;
    output trig,IN1, IN2, IN3, IN4,left_pwm, right_pwm;
    output [15:0] LED;
    output [3:0] an;
    output [6:0] DISPLAY;

    //wire [2:0] last_mode;
    reg [2:0] mode, last_mode, next_mode;
    reg [1:0] type, next_type;
    reg clk_turn_en, clk_blink_en, Seven, turn;

    wire [7:0] RxData;
    //wire [19:0] distance;
    wire [15:0] SSD;
    wire [3:0] dig1, dig2, dig3, dig4;
    wire clk_turn;
    wire clk_blink;
    wire stop;


    motor A(
        .clk(clk),
        .rst(rst),
        .mode(mode),
        .pwm({left_pwm, right_pwm}),
        .l_IN({IN1, IN2}),
        .r_IN({IN3, IN4})
    );

    sonic_top B(
        .clk(clk), 
        .rst(rst), 
        .Echo(echo), 
        .Trig(trig),
        .stop(stop)
    );

    bluetooth C(
        .clk(clk),
        .rst(rst),
        .RxD(RxD),
        .RxData(RxData)
    );

    SevenSegment D(
	    .clk(clk),
	    .rst(rst),
	    .RxNum(SSD),
        .display(DISPLAY),
	    .an(an)
    );
    

    Turning_time E ( 
        .clk(clk),
        .en(clk_turn_en), 
        .pause(stop),  
        .clkdelay(clk_turn)
    );

    Timer F ( 
        .clk(clk),
        .en(clk_blink_en),
        .pause(1'b0),
        .clkdelay(clk_blink)
    );



    assign LED = {mode, (!clk_blink && clk_blink_en) ? 11'b11111111111 : 11'd0, turn, clk_turn_en};
    //assign stop = (distance < 20) ? 1'b1 : 1'b0;


    assign dig1 = RxData % 10;
    assign dig2 = (RxData/10) % 10;
    assign dig3 = (RxData/100) % 10;
    assign dig4 = (RxData/1000) % 10;

   
    assign SSD = clk_blink_en ? (!clk_blink ? {4'd10, 4'd10, 4'd10, 4'd10} : {4'd11, 4'd11, 4'd11, 4'd11}) : 
                                (Seven ? {dig4, dig3, dig2, dig1} : 16'd0);
    
    //Testing
    //assign last_mode = mode;

    parameter Stop = 3'b000, 
    Go = 3'b011, 
    Left = 3'b010, 
    Right = 3'b001, 
    Left_B = 3'b101, 
    Right_B = 3'b110, 
    Back = 3'b100;

always @(posedge clk) begin
    if (rst) begin
        mode <= Stop;
        turn <= 0;
        Seven <= 1;
    end if (stop) begin
          mode <= Stop;
           clk_blink_en <= 1;
     end else begin
          Seven <= 1;
          clk_blink_en <= 0;
                    if(RxData == 111) begin 
                        mode <= Go;  
                        turn <= 0;
                        clk_turn_en <= 0;
                    end else if(RxData == 247 || RxData == 116) begin 
                        clk_turn_en <= 1;        
                        if(!turn) mode <= Left;
                        else mode <= Go;
                        if(clk_turn) begin
                            clk_turn_en <= 0;
                            turn <= 1;    
                        end
                    end else if(RxData == 186 || RxData == 255) begin   
                        clk_turn_en <= 1;        
                        if(!turn) mode <= Right;  
                        else mode <= Go;  
                        if(clk_turn) begin
                            clk_turn_en <= 0;
                            turn <= 1;     
                        end
                    end else if(RxData == 251 || RxData == 237 || RxData == 178 || RxData == 181) begin 
                        mode <= Back;
                        turn <= 0;
                        clk_turn_en <= 0;
                    end else if (RxData == 112 || RxData == 184 || RxData == 56) begin
                        mode <= Stop;
                    end else begin
                        mode <= Stop; 
                        turn <= 0;
                        clk_turn_en <= 0;
                    end  
                end
end
// always@(posedge clk, posedge rst)begin
//     if(rst) begin
//       mode <= Stop;  
//     end else begin
//         mode <= next_mode;
//     end     
// end

// always @(*) begin
//     last_mode = mode;
// end

// always @(posedge clk) begin
//     if (rst) begin
//         mode <= Stop;
//     end if (stop) begin
//          mode <= Stop;
//     end else begin
//         case (type)
//           2'b01  :  mode <= Go;
//           2'b10  : begin
//             case (mode)//atau lastmode 
//         Stop    : begin
//             turn <= 0;
//             clk_turn_en <= 0;
//             case (RxData)
//             111    :  mode <= Go; //go
//             247, 116 : begin
//                  clk_turn_en <= 1;
//                  if(turn == 0) begin
//                              mode <= Left;
//                             turn <= 1; 
//                         end else begin
//                               mode <= Go;
//                         end
//                 if(clk_turn) begin
//                     clk_turn_en <= 0;
//                     turn <= 1;     
//                 end
//             end 
//             186, 255 :begin
//                 clk_turn_en <= 1;
//                  if(turn == 0) begin
//                              mode <= Right;
//                             turn <= 1; 
//                         end else begin
//                               mode <= Go;
//                         end
//                 if(clk_turn) begin
//                     clk_turn_en <= 0;
//                     turn<= 1;     
//                 end
//             end 
//             251, 237, 178, 181 :  mode <= Back;
//             112, 184, 56 :  mode <= Stop;
//                 default:  mode <= Stop;//last_mode?
//             endcase
//         end 
//         Go : begin
//             turn <= 0;
//             clk_turn_en <= 0;
//             case (RxData)
//             111    :  mode <= Go; 
//             247, 116 : begin
//                  clk_turn_en <= 1;
//                  if(turn == 0) begin
//                              mode <= Left;
//                             turn <= 1; 
//                         end else begin
//                               mode <= Go;
//                         end
//                 if(clk_turn) begin
//                     clk_turn_en <= 0;
//                     turn <= 1;     
//                 end
//             end 
//            186, 255 :begin
//                 clk_turn_en <= 1;
//                  if(turn == 0) begin
//                              mode <= Right;
//                             turn <= 1; 
//                         end else begin
//                               mode <= Go;
//                         end
//                 if(clk_turn) begin
//                     clk_turn_en <= 0;
//                     turn <= 1;     
//                 end
//             end 
//             251, 237, 178, 181 :  mode <= Back;
//             112, 184, 56 :  mode <= Stop;
//                 default:  mode <= Go;
//             endcase
//         end
//         Back : begin
//             turn <= 0;
//             clk_turn_en <= 0;
//             case (RxData)
//             111    :  mode <= Go; 
//            247, 116 : begin
//                  clk_turn_en <= 1;
//                  if(turn == 0) begin
//                              mode <= Left;
//                             turn <= 1; 
//                         end else begin
//                               mode <= Go;
//                         end
//                 if(clk_turn) begin
//                     clk_turn_en <= 0;
//                     turn<= 1;     
//                 end
//             end 
//             186, 255 :begin
//                 clk_turn_en <= 1;
//                  if(turn == 0) begin
//                              mode <= Right;
//                             turn <= 1; 
//                         end else begin
//                               mode <= Go;
//                         end
//                 if(clk_turn) begin
//                     clk_turn_en <= 0;
//                     turn <= 1;     
//                 end
//             end 
//             251, 237, 178, 181 :  mode <= Back;
//             112, 184, 56 :  mode <= Stop;
//                 default:  mode <= Back;
//             endcase
//         end
//         Left, Right, Left_B, Right_B : begin //if not work add more state
//             case (RxData)
//             111    :  mode <= Go; 
//             247, 116 : begin
//                  clk_turn_en <= 1;
//                  if(turn == 0) begin
//                              mode <= Left;
//                             turn<= 1; 
//                         end else begin
//                               mode <= Go;
//                         end
//                 if(clk_turn) begin
//                     clk_turn_en <= 0;
//                     turn <= 1;     
//                 end
//             end 
//            186, 255 :begin
//                 clk_turn_en <= 1;
//                  if(turn == 0) begin
//                             mode <= Right;
//                             turn <= 1; 
//                         end else begin
//                             mode <= Go;
//                         end
//                 if(clk_turn) begin
//                     clk_turn_en <= 0;
//                     turn <= 1;     
//                 end
//             end 
//             251, 237, 178, 181 : mode <= Back;
//             112, 184, 56 : mode <= Stop;
//                 default: begin
//                     mode <= Go;
//                 end
//             endcase
//         end
//             default: begin
//                 turn <= 0;
//                 clk_turn_en <= 0;
//                 mode <= Stop;
//             end
//             endcase
//           end 
//             //default: 
//         endcase
        
//     end
// end

//rasanya pakai nextmode
// always @(posedge clk) begin
//     if (rst) begin
//        // clk_turn_en <= 0;
//             Seven <= 1;
//            // turn <= 0;
//             clk_blink_en <= 0;
//     end if(stop) begin
//          clk_blink_en <= 1;
//         // clk_turn_en <= 0;
//             Seven <= 1;
//         //    turn <= 0;
//     end
//     else begin
//         case (type)
//          2'b01   : Seven <= 1;
//          2'b10   : begin
//             //testing
//             clk_u_turn_en <= 0;
//             clk_rotate_en <= 0;   
//             Seven <= 1;   
//             clk_blink_en <= 0;
//             case (next_mode) //kalau ga berhasil ya buat satu"
//             Go,  Back, Stop : begin
//                 //turn <= 0;
//                 //clk_turn_en <= 0;
//                 // if(clk_turn) begin
//                 //     clk_turn_en <= 0;
//                 //     turn <= 1;     
//                 // end
//             end
//             Left, Right, Left_B, Right_B : begin
//                 // clk_turn_en <= 1;
//                 // if(clk_turn) begin
//                 //     clk_turn_en <= 0;
//                 //     turn <= 1;     
//                 // end
//             end
//                 //default: 
//             endcase
//          end
//             default: begin
//                 //turn <= 0;
//                 //clk_turn_en <= 0;
//                 // if(clk_turn) begin
//                 //     clk_turn_en <= 0;
//                 //     turn <= 1;     
//                 // end     
//             end
//         endcase
//     end
// end

endmodule

module Timer(clk, en, pause, clkdelay);
    input clk,en,pause;
    output clkdelay;
    parameter n = 26;
    reg [n:0] ctr = 0;
   //wire [n:0] next_num;

    always@(posedge clk) begin
        if(!en) begin
            ctr <= 0;
        end else begin
            if(!pause) begin
                ctr <= ctr+1;
            end
        end
    end
    assign clkdelay = pause ? 0 : ctr[n];
endmodule



module Turning_time (clk, en, pause, clkdelay); 
    input clk,en,pause;
    output clkdelay;
    parameter n = 26;
    reg [n:0] ctr = 0;
    //reg [n:0] next_num;

    always@(posedge clk) begin
        if(!en) begin
            ctr <= 0;
        end else begin
            if(!pause) begin
                if (ctr != 100_000_000) begin
                    ctr <= ctr +1;
                end else begin
                    ctr <= 0;
                end
                //num <= next_num;
            end
        end
    end

    // always @(*) begin
    //     if (num != 100_000_000) begin
    //         next_num = num + 1;
    //     end else begin
    //         next_num = 0;
    //     end
    // end
    //assign next_num = (num != 100_000_000) ? (num + 1) : 0;
    //assign clk_div = num[n];
    assign clkdelay = pause ? 0 : (ctr < 50_000_000) ? 0 : 1;
endmodule









