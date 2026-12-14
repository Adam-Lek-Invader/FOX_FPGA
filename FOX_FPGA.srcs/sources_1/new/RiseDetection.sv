`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 16.11.2026 16:01:37
// Design Name: 
// Module Name: RiseDetection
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

module RiseDetection #(
    parameter N_INP = 16,
    parameter FRAC_N = 10,   // does not change the divider module
    // 10000001110 = 1.013671875 = 101.367 %
    parameter [N_INP+FRAC_N-1:0] RISE_CHANGE = 11'b10000001110 //bit representation of fixed point
)(
    input wire in_clk,
    input wire in_en,
    input wire in_rst,
    input wire in_flag_input_ready,
    input wire [N_INP-1:0] in_cur_data,
    input wire [N_INP-1:0] in_past_data,
    output reg [N_INP+FRAC_N-1:0] out_rise_sol = 0,
    output reg out_rise_pulse = 0,
    output reg out_EOD = 0  //End of Detection pulse when all data goes through
);

typedef enum {WAIT_FOR_DATA, DIVISION, COMAPRING, OUT_READY} state_t;
state_t state = WAIT_FOR_DATA;

reg [N_INP-1:0] cur_data_buff, past_data_buff;
reg tvalid = 0;
wire [N_INP+FRAC_N-1:0] w_div_out;

always @(posedge in_clk)
begin
    if(in_rst == 1)
    begin
        state <= WAIT_FOR_DATA;
        out_rise_sol <= 0;
        out_rise_pulse <= 0;
        out_EOD <= 0;
        tvalid <= 0;
    end else
    if(in_en == 1)
    begin
        case(state)
            WAIT_FOR_DATA:
            begin
                if(in_flag_input_ready == 1)
                begin
                    cur_data_buff <= in_cur_data;
                    past_data_buff <= in_past_data;
                    tvalid <= 1; //enable division
                    state <= DIVISION;
                end
            end 
            
            DIVISION:
            begin
                tvalid <= 0;
                if(div_ready == 1)
                begin
                    out_rise_sol <= w_div_out;
                    state <= COMAPRING;
                end
            end
            
            COMAPRING:
            begin
                if(out_rise_sol > RISE_CHANGE)
                begin
                    out_rise_pulse <= 1;
                end
                state <= OUT_READY;
                out_EOD <= 1;
            end
            
            OUT_READY: 
            begin
                out_rise_pulse <= 0;
                out_EOD <= 0;
                state <= WAIT_FOR_DATA;
            end
            
        endcase
    end
end

div_gen_0 div_gen_inst_0(
    .s_axis_divisor_tdata(past_data_buff), //in y in x/y
    .s_axis_divisor_tready(), //out ??
    .s_axis_divisor_tvalid(tvalid), //in flag if the data is ready to be computed
    
    .s_axis_dividend_tdata(cur_data_buff), //in x in x/y
    .s_axis_dividend_tready(), //out ??
    .s_axis_dividend_tvalid(tvalid), //in flag if the data is ready to be computed
    
    .aclk(in_clk),
    .m_axis_dout_tdata(w_div_out), //out data
    .m_axis_dout_tuser(), //out ??
    .m_axis_dout_tvalid(div_ready) //out division ready sign
);


endmodule
