`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 20.11.2026 14:30:11
// Design Name: 
// Module Name: FULL_MODULE_TEST_MAIN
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


module FULL_MODULE_TEST_MAIN();
    
    // CLOCK
    reg CLK100MHZ = 0;
    always #5 CLK100MHZ = ~CLK100MHZ;

    FULL_TEST_001 ft001_inst ( .clk(CLK100MHZ), .done() );





endmodule
