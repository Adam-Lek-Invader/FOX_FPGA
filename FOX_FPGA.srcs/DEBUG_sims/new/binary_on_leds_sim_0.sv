`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.11.2026 13:08:23
// Design Name: 
// Module Name: binary_on_leds_sim_0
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


module binary_on_leds_sim_0(
    input wire clk,
    output reg done = 0
);

reg [2:0] sw = 0;
reg [11:0] ADC_read [4:0];
wire [3:0] w_LEDS;

DEBUG_binaryOnLeds DEBUG_binaryOnLeds_inst(
    .clk(clk),
    .sw(sw),  //[2:0]
    .ADC4(ADC_read[0]),
    .ADC5(ADC_read[1]),
    .ADC6(ADC_read[2]),
    .ADC7(ADC_read[3]),
    .TEMP(ADC_read[4]),    
    .out_LEDS(w_LEDS) //[3:0]
);

reg [11:0] clk_cnt = 0;
always @(posedge clk)
begin
    clk_cnt <= clk_cnt + 1;
    case(clk_cnt)
        1:
        begin 
            ADC_read[0] <= 12'hFFF;
            ADC_read[1] <= 12'hAF2;
            ADC_read[2] <= 12'hB0F;
            ADC_read[3] <= 12'h8FF;
            ADC_read[4] <= 12'h1F0;
        end
        5: sw <= 1;
        14: sw <= 2;
        19: sw <= 3;
        25: sw <= 4;
        30: sw <= 5;    //default
        
        
        100: done <= 1;
    
    endcase
end


endmodule
