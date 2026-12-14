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


module DEBUG_RGB_FSM #(
    parameter CALIBRATION_CLK_CNT = 300_000_00 //10ns
)
(
    input i_clk,
    input [1:0] FSM_state,
    output reg o_rgb_r = 0,
    output reg o_rgb_b = 0,
    output reg o_rgb_g = 0
);

//typedef enum logic [1:0] {CALIBRATION, IDLE, FLARE, SHUTDOWN} FSM_state_t;

//Shutdwon - const R
//Nominal - const G
//flareFade - B
//Calibration - pulsing G

reg [$clog2(CALIBRATION_CLK_CNT)-1:0] CalibClkCnt = 0;

always @(posedge i_clk)
begin
    case(FSM_state)
        0: //CALIBRATION
        begin
            {o_rgb_r, o_rgb_b} <= 2'b00;
            CalibClkCnt <= CalibClkCnt + 1;
            if(CalibClkCnt >= CALIBRATION_CLK_CNT) begin
                o_rgb_g <= ~o_rgb_g;
                CalibClkCnt <= 0;
            end
        end
        
        1: //IDLE
        begin
            {o_rgb_r, o_rgb_g, o_rgb_b} <= 3'b010;
        end
        
        2: //FLARE
        begin
            {o_rgb_r, o_rgb_g, o_rgb_b} <= 3'b001;
        end
        
        3: //SHUTDOWN
        begin
            {o_rgb_r, o_rgb_g, o_rgb_b} <= 3'b100;
        end
    endcase
end

endmodule
