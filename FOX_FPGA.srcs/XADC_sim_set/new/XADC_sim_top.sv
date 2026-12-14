`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.11.2026 21:10:14
// Design Name: 
// Module Name: XADC_sim_top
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


module XADC_sim_top(
    );

    // clock for sim
    reg CLK = 0;
    always #5 CLK <= ~CLK;
    
    // signals
    
    
    // XADC module
    XADC_controller xadc_controller(
        .clk(CLK),
        .temp(),
        .adc4(),
        .adc5(),
        .adc6(),
        .adc7(),
        .data_ready(),
        .t_valid(),
        
        .vp_in(vp_in),
        .vn_in(vn_in),
        .vaux4_p(vaux4_p),
        .vaux4_n(vaux4_n),
        .vaux5_p(vaux5_p),
        .vaux5_n(vaux5_n),
        .vaux6_p(vaux6_p),
        .vaux6_n(vaux6_n),
        .vaux7_p(vaux7_p),
        .vaux7_n(vaux7_n)
    );
    






endmodule
