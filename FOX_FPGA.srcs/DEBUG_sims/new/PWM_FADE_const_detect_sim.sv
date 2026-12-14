`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.11.2026 13:44:14
// Design Name: 
// Module Name: PWM_FADE_const_detect_sim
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


module PWM_FADE_const_detect_sim(
    input clk,
    output reg done=0
);

wire w_out_PWM;
reg en_pulse = 1;

DEBUG_PWM_fade DEBUG_PWM_fade_0(
    .clk(clk),
    .en_pulse(en_pulse),
    .out_PWM(w_out_PWM)
);

endmodule
