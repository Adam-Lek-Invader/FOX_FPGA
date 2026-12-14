`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 14.10.2026 20:10:23
// Design Name: 
// Module Name: LED_test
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



module LED_test(
    input wire clk100MHz,
    output wire [3:0] leds
    );
    
    localparam CLK_MAX_CNT = 27'd100_000_000;
    
    reg [26:0] clk_reg = 0;   //100MHz -> 1Hz = 1/10^(8) 
    reg [3:0] led_state = 0;
    
    assign leds = led_state;
    
    always @(posedge clk100MHz) begin
        clk_reg <= clk_reg + 1;
        if (clk_reg == CLK_MAX_CNT) begin
            led_state <= led_state + 1;
            clk_reg <= 0;
        end
    end
       
endmodule



