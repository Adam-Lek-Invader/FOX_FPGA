`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.11.2026 12:28:59
// Design Name: 
// Module Name: DEBUG_binaryOnLeds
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


module DEBUG_binaryOnLeds(
    input wire clk,
    input wire [3:0] sw,
    input wire [11:0] ADC4,
    input wire [11:0] ADC5,
    input wire [11:0] ADC6,
    input wire [11:0] ADC7,
    input wire [11:0] TEMP,
    input wire [3:0] i_FIRST_4_BITS,
    output wire [3:0] out_LEDS
);

// divider by 2^8
reg [3:0] LEDS = 0;
reg sw_test = 0;

assign out_LEDS = LEDS;
always @(posedge clk)
begin
    case(sw)
        4'b0000: LEDS <= (sw_test ? 4'b0101 : 4'b1010);
        1: LEDS <= ADC4[11:8];
        2: LEDS <= ADC5[11:8];
        3: LEDS <= ADC6[11:8];
        4: LEDS <= ADC7[11:8];
        8: LEDS <= i_FIRST_4_BITS;
        
        default: LEDS <= TEMP[11:8];
    endcase
end

always @(posedge sw[0]) sw_test <= ~sw_test;




endmodule
