`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.11.2026 12:36:18
// Design Name: 
// Module Name: DEBUG_PWM_fade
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


/* this module uses 3 clks:
clk (input port) - 100MHz
PWM_cycle_clk (clock for PWM implementation) - 1kHz = 1ms
PWM_internal_clk (for changes during the cycle (for 10b res = must be 1024kHz; 100MHz -> 1024kHz -> clk_pres = 49)
PWM FADE time = 10ns(100MHz) * 2**PWM_RES * 2**PWM_RES * 2 * (MAIN_CLK_PRE+1)
*/
module DEBUG_PWM_fade #(
    parameter PWM_RES = 10,
    parameter MAIN_CLK_PRE = 49,
    parameter CLK_CNT_N = 8
)(
    input clk,
    input en_pulse,
    output out_PWM
);

reg pwm_tick = 0;
reg PWM_internal_clk = 0;
reg [PWM_RES-1:0] PWM_duty = 0;
reg [PWM_RES-1:0] PWM_cur_cycle = 0;
reg en = 0;
assign out_PWM = (PWM_duty > PWM_cur_cycle ? 1'b1 : 1'b0);
// internal clk and detection
reg [CLK_CNT_N-1:0] clk_cnt = 0;
always @(posedge clk)
begin
    if(en_pulse == 1)
    begin
        en <= 1;
        PWM_duty <= { (PWM_RES){1'b1} };
        PWM_cur_cycle <= 1;
        clk_cnt <= 0;
    end else if(en == 1) begin
        if(clk_cnt == MAIN_CLK_PRE)
        begin
            clk_cnt <= 0;
            pwm_tick <= ~pwm_tick;
            
            if(pwm_tick == 1)
            begin
                PWM_cur_cycle <= PWM_cur_cycle + 1;
                if(PWM_cur_cycle == 0)
                begin
                    PWM_duty <= PWM_duty - 1;
                    if(PWM_duty == 1) en <= 0;
                end
            end
            
        end else clk_cnt <= clk_cnt + 1;
    end    
end



endmodule






