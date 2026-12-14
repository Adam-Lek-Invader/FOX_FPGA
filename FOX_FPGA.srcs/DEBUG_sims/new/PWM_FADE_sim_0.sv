`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.11.2026 13:44:52
// Design Name: 
// Module Name: PWM_FADE_sim_0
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


module PWM_FADE_sim_0(
    input clk,
    output reg done=0
);

wire w_out_PWM;
reg en_pulse = 0;

DEBUG_PWM_fade DEBUG_PWM_fade_0(
    .clk(clk),
    .en_pulse(en_pulse),
    .out_PWM(w_out_PWM)
);

initial
begin
    #10 en_pulse <= 1;
    #10 en_pulse <= 0;
end


endmodule
