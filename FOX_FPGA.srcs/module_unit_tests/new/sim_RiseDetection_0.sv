`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 17.11.2026 20:13:59
// Design Name: 
// Module Name: sim_RiseDetection_0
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


module sim_RiseDetection_0(
    input wire clk,
    output reg done=0
);

localparam N_INP = 16;
localparam FRAC_N = 10;

reg [7:0] clk_cnt = 0;
always @(posedge clk) clk_cnt <= clk_cnt + 1;

reg en = 1;
reg rst = 0;
reg inp_ready = 0;
reg [N_INP-1:0] in_cur_data = 0;
reg [N_INP-1:0] in_past_data = 0;
wire [N_INP+FRAC_N-1:0] w_rise_sol;
wire w_rise_pulse, w_EOD;

reg [N_INP+FRAC_N-1:0] expected_rise_sol = 0;
reg expected_rise_pulse = 0;

always @(posedge clk)
begin
    if(w_EOD == 1)
    begin
        if(expected_rise_pulse != w_rise_pulse) $stop(1);
        if(expected_rise_sol != w_rise_sol) $stop(1);
    end
end

reg [N_INP-1:0] data_buff0;
always @(posedge clk)
begin
    case(clk_cnt)
        // same inputs
        4: data_buff0 <= $random;
        5:
        begin
            in_cur_data <= data_buff0;
            in_past_data <= data_buff0;
            inp_ready <= 1;
            expected_rise_pulse <= 0;
            expected_rise_sol[10:0] <= 11'b1_00000_00000;
        end
        6: inp_ready <= 0;
        
        // rise!!
        37: in_cur_data <= 0;
        38: in_past_data <= 0;
        39: expected_rise_sol <= 0;
        40:
        begin
            in_cur_data[2:0] <= 3'd4;
            in_past_data[2:0] <= 3'd1;
            inp_ready <= 1;
            expected_rise_pulse <= 1;
            expected_rise_sol[12:10] <= 3'd4;
        end
        41: inp_ready <= 0;
        
        // not rise...
        77: in_cur_data <= 0;
        78: in_past_data <= 0;
        79: expected_rise_sol <= 0;
        80:
        begin
            in_cur_data[3:0] <= 4'd4;
            in_past_data[3:0] <= 4'd8;
            inp_ready <= 1;
            expected_rise_pulse <= 0;
            expected_rise_sol[9:0] <= 10'b10000_00000;
        end
        81: inp_ready <= 0;
        
        
        200: done <= 1;
    
    
    endcase
end

// dont use parameter, because this module cannot be fully universal and thus test also wont be fully universal
RiseDetection RiseDetection_0(
    .in_clk(clk),
    .in_en(en),
    .in_rst(rst),
    .in_flag_input_ready(inp_ready),
    .in_cur_data(in_cur_data), //[N_INP-1:0] 
    .in_past_data(in_past_data), //[N_INP-1:0] 
    .out_rise_sol(w_rise_sol), //[N_INP+FRAC_N-1:0] 
    .out_rise_pulse(w_rise_pulse),
    .out_EOD(w_EOD)
);

endmodule
