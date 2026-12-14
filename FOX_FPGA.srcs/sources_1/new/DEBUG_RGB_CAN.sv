`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12.12.2026 00:26:07
// Design Name: 
// Module Name: DEBUG_RGB_FSM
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


module DEBUG_RGB_CAN (
    input i_clk,
    input i_CAN_ERROR,
    input i_CAN_MODULE_READY,
    output o_rgb_r,
    output o_rgb_b,
    output o_rgb_g
);

assign o_rgb_r = i_CAN_ERROR;
assign o_rgb_g = i_CAN_MODULE_READY;
assign o_rgb_b = 0;

endmodule
