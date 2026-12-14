`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.11.2026 13:06:18
// Design Name: 
// Module Name: DEBUG_SIM_MAIN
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

parameter DONE_N = 3;

module DEBUG_SIM_MAIN();

wire [DONE_N-1:0] done;
reg clk = 0;
initial while(1) #5 clk <= ~clk;

always @(posedge clk) if(&done == 1) $finish(1);


binary_on_leds_sim_0 binary_on_leds_sim_0_inst ( .clk(clk), .done(done[0]) );
PWM_FADE_const_detect_sim PWM_FADE_const_detect_sim_ints ( .clk(clk), .done(done[1]) );
PWM_FADE_sim_0 PWM_FADE_sim_0_inst ( .clk(clk), .done(done[2]) );

endmodule
