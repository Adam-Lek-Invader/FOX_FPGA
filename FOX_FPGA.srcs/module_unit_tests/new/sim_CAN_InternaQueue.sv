`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10.12.2026 16:01:37
// Design Name: 
// Module Name: sim_CAN_InternaQueue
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


module sim_CAN_InternaQueue(
    input clk,
    output reg done = 0
);

reg i_newTX = 0, i_CAN_readyForTX = 0;
wire Q_ERROR, o_CAN_TX_valid;
reg [63:0] i_new_TX_data = 0;
reg [3:0] i_new_TX_len = 0;
reg [10:0] i_new_TX_ID = 0;
wire [63:0] o_CAN_TX_data;
wire [3:0] o_CAN_TX_len;
wire [10:0] o_CAN_TX_ID;

CAN_InternalQueue CAN_InternalQueue_inst (
    .i_clk(clk),
    .i_newTX(i_newTX),
    .Q_ERROR(Q_ERROR),
    
    // CAN
    .i_CAN_readyForTX(i_CAN_readyForTX),
    .o_CAN_TX_valid(o_CAN_TX_valid),
    
    .i_new_TX_data(i_new_TX_data), //64b
    .i_new_TX_len(i_new_TX_len),   //4b
    .i_new_TX_ID(i_new_TX_ID), //11b
    .o_CAN_TX_data(o_CAN_TX_data), //64b
    .o_CAN_TX_len(o_CAN_TX_len),  //4b
    .o_CAN_TX_ID(o_CAN_TX_ID)   //11b
);


// 8 states to test: q_len==0, i_newTX, CAN_ready
// later called by their if results (x, x, x)


initial
begin
    // (0, 0, 1)
    #100;
    i_CAN_readyForTX = 1;
    #30;
    i_CAN_readyForTX = 0;
    
    // (0, 1, 0)
    #20;
    i_new_TX_data = 111;
    i_new_TX_len = 13;
    i_new_TX_ID = 7;
    #40;
    #10; i_newTX = 1;
    #10; i_newTX = 0;
    #40 i_CAN_readyForTX = 1;
    #10 i_CAN_readyForTX = 0;
    
    // (1, 1, 0)  2 in que
    i_new_TX_data = 211;
    i_new_TX_len = 17;
    i_new_TX_ID = 9;
    i_newTX = 1;
    #10; i_newTX = 0;
    i_new_TX_data = 311;
    i_new_TX_len = 21;
    i_new_TX_ID = 11;
    i_newTX = 1;
    #10; i_newTX = 0;
    
    // (1, 0, 1) 1 less in que
    #40;
    i_CAN_readyForTX = 1;
    #10 i_CAN_readyForTX = 0;
    
    // (1, 1, 1) // 1 in que
    #40;
    i_new_TX_data = 751;
    i_new_TX_len = 19;
    i_new_TX_ID = 6;
    i_newTX = 1;
    i_CAN_readyForTX = 1;
    #10 i_newTX = 0;
    #40 i_CAN_readyForTX = 0;
    
    // fill que
    #40
    i_new_TX_data = $random;
    i_new_TX_len = $random;
    i_new_TX_ID = $random;
    i_newTX = 1;
    #10 i_newTX = 0;
    i_new_TX_data = $random;
    i_new_TX_len = $random;
    i_new_TX_ID = $random;
    i_newTX = 1;
    #10 i_newTX = 0;
    
    
    // empty the que
    #40; 
    #40 i_CAN_readyForTX = 1;
    #40 i_CAN_readyForTX = 0;
    
end

endmodule
