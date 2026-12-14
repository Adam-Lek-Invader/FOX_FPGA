`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02.12.2026 16:52:03
// Design Name: 
// Module Name: TEST_PWM_FADE
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module TEST_PWM_FADE(
    input wire clk,
    output reg done = 0
);
reg en_pulse = 0;
wire PWM;

DEBUG_PWM_fade #(
    .PWM_RES(10),
    .MAIN_CLK_PRE(0), // = 0 <=> time of pwm = 20_971_520 ns = 20ms
    .CLK_CNT_N(8)
) pwm_fade_inst0 (
    .clk(clk),
    .en_pulse(en_pulse),
    .out_PWM(PWM)
);
wire PWM_ENABLED = pwm_fade_inst0.en;
wire [9:0] PWM_DUTY = pwm_fade_inst0.PWM_duty; //decreases with time

initial
begin
    // test pwm enable
    #10 
    if(PWM_ENABLED) $stop(1);
    if(PWM) $stop(1);
    #10 
    en_pulse = 1;
    #10
    en_pulse = 0; 
    if(~PWM_ENABLED) $stop(1);
    #20 
    if(~PWM) $stop(1);
    
    // check if pwm turns off after 
    fork 
        begin
            wait(~PWM_ENABLED);
        end
        
        begin
            #21_000_000;   //about 21ms written in ns
            $stop(1);
        end
    join_any
    disable fork;
    
    // test if PWM is disabled
    #10;
    if(PWM) $stop(1);

    // test if resetting with new pulse works
    #20;
    en_pulse = 1;
    #20
    en_pulse = 0; 
    wait(PWM_DUTY == 512);
    en_pulse = 1;
    #20
    en_pulse = 0;
    #20
    if(PWM_DUTY <= 512) $stop(1);    
    if(~PWM_ENABLED) $stop(1);
    
    // check if pwm turns off after 
    fork 
        begin
            wait(~PWM_ENABLED);
        end
        
        begin
            #21_000_000;   //about 21ms written in ns
            $stop(1);
        end
    join_any
    disable fork;
    
    done = 1;
end


endmodule
