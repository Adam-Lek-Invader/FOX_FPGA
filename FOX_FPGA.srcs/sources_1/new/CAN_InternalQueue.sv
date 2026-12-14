`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08.12.2026 21:24:18
// Design Name: 
// Module Name: CAN_InternalQueue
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


module CAN_InternalQueue #(
    parameter Q_LEN = 4
)(
    input i_clk,
    input i_rst,
    input i_newTX,
    output reg Q_ERROR = 0,
    
    // CAN
    input i_CAN_readyForTX,
    output reg o_CAN_TX_valid = 0,
    
    input [63:0] i_new_TX_data, 
    input [3:0] i_new_TX_len,
    input [10:0] i_new_TX_ID,
    output reg [63:0] o_CAN_TX_data = 0,
    output reg [3:0] o_CAN_TX_len = 0,
    output reg [10:0] o_CAN_TX_ID = 0
);

reg [ $clog2(Q_LEN) : 0 ] que_len = 0;  //1b bigger than Q_LEN
reg one_TX_available = 0;
reg [63:0] que_data [Q_LEN : 1];
reg [3:0] que_data_len [Q_LEN : 1];
reg [10:0] que_data_ID [Q_LEN : 1];

wire CAN_TX_really_available = (i_CAN_readyForTX && one_TX_available);

always @(posedge i_clk)
begin
    if(i_rst) begin
        o_CAN_TX_valid <= 0;
        one_TX_available <= 0;
        que_len <= 0;
    end else begin
        // 4 states dependend on q_len>0, CAN_ready, newTX (where 1 state is do nothing)
        if( (i_newTX && ~i_CAN_readyForTX) ||  i_newTX && que_len == 0) begin //0 in buffer, new packet coming and CAN ready, but we first buffer
            que_len <= que_len + 1;
            que_data[que_len + 1] <= i_new_TX_data;
            que_data_len[que_len + 1] <= i_new_TX_len;
            que_data_ID[que_len + 1] <= i_new_TX_ID;
        end else if(i_newTX && CAN_TX_really_available && que_len > 0) begin //change value in place
            //que_len <= que_len;
            que_data[que_len] <= i_new_TX_data;
            que_data_len[que_len] <= i_new_TX_len;
            que_data_ID[que_len] <= i_new_TX_ID;
            o_CAN_TX_data <= que_data[que_len];
            o_CAN_TX_len <= que_data_len[que_len];
            o_CAN_TX_ID <= que_data_ID[que_len];
            one_TX_available <= 0;
        end else if(CAN_TX_really_available && que_len > 0) begin //q_len>0 && i_newTX==0 && CAN_READY=1
            que_len <= que_len - 1;
            o_CAN_TX_data <= que_data[que_len];
            o_CAN_TX_len <= que_data_len[que_len];
            o_CAN_TX_ID <= que_data_ID[que_len];
            one_TX_available <= 0;
        end
        
        if(que_len > Q_LEN+1) Q_ERROR <= 1;
        
        // CAN Wrapper control
        if(i_CAN_readyForTX && que_len > 0) o_CAN_TX_valid <= 1;
        else o_CAN_TX_valid <= 0;
    
        // check if can ready went to zero, so that another data can be transmitted to CAN Wrapper
        if(~i_CAN_readyForTX && ~one_TX_available) one_TX_available <= 1;
    end
end



endmodule
