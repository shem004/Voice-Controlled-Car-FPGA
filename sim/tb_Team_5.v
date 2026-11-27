`timescale 1ns / 1ps
// Testbench for the top module Team_5.
// Simulates the HC-06 Bluetooth module (UART, 9600 baud) and the HC-SR04 echo,
// then checks that the car switches to the expected movement mode.
//
// Run:  iverilog -g2005 -o sim/tb.vvp sim/tb_Team_5.v src/*.v && vvp sim/tb.vvp

module tb_Team_5;
    reg clk = 0, rst = 1, echo = 0, RxD = 1;
    wire trig, IN1, IN2, IN3, IN4, left_pwm, right_pwm;
    wire [15:0] LED;
    wire [3:0] an;
    wire [6:0] DISPLAY;

    Team_5 dut(
        .clk(clk), .rst(rst), .echo(echo), .RxD(RxD),
        .trig(trig), .IN1(IN1), .IN2(IN2), .IN3(IN3), .IN4(IN4),
        .left_pwm(left_pwm), .right_pwm(right_pwm),
        .LED(LED), .an(an), .DISPLAY(DISPLAY)
    );

    always #5 clk = ~clk;              // 100 MHz

    localparam BIT_NS = 104_167;       // 1 / 9600 baud
    integer errors = 0;

    // Send one 8N1 UART byte, LSB first
    task send_byte(input [7:0] b);
        integer i;
        begin
            RxD = 0; #BIT_NS;          // start bit
            for (i = 0; i < 8; i = i + 1) begin
                RxD = b[i]; #BIT_NS;
            end
            RxD = 1; #(BIT_NS * 2);    // stop bit + idle
        end
    endtask

    // Simulate an echo pulse of the given length (longer = farther away)
    task echo_pulse(input integer us);
        begin
            echo = 1; #(us * 1000);
            echo = 0; #20_000;
        end
    endtask

    // mode is shown on LED[15:13]; {IN1,IN2} = left motor, {IN3,IN4} = right motor
    task check(input [8*8-1:0] name, input [2:0] mode, input [3:0] dirs);
        begin
            if (LED[15:13] === mode && {IN1, IN2, IN3, IN4} === dirs)
                $display("PASS  %0s  mode=%b  IN1-4=%b", name, LED[15:13], {IN1, IN2, IN3, IN4});
            else begin
                $display("FAIL  %0s  mode=%b (want %b)  IN1-4=%b (want %b)",
                         name, LED[15:13], mode, {IN1, IN2, IN3, IN4}, dirs);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        #100 rst = 0;
        echo_pulse(3000);              // ~50 cm: path is clear

        send_byte(8'd111); #1000; check("Go",       3'b011, 4'b1010);
        send_byte(8'd251); #1000; check("Backward", 3'b100, 4'b0101);
        send_byte(8'd112); #1000; check("Stop",     3'b000, 4'b0000);
        send_byte(8'd247); #1000; check("Left",     3'b010, 4'b1001);
        send_byte(8'd186); #1000; check("Right",    3'b001, 4'b0110);

        send_byte(8'd111); #1000; check("Go",       3'b011, 4'b1010);
        echo_pulse(500);   #1000; check("Obstacle", 3'b000, 4'b0000);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
