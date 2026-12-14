`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 27.11.2026 14:12:57
// Design Name: 
// Module Name: ADC_averaging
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


module ADC_averaging #(
    parameter ADC_N = 12,   //bits of ADC measurements
    parameter AVG_SAM_N = 6 //averaging = 2^(AVG_SAM_N)
)
(
    input wire i_clk,
    input wire i_rst,
    input wire i_data_valid_pulse,
    input wire [ADC_N-1:0] i_data,
    output reg [ADC_N-1:0] o_data = 0,
    output reg o_data_valid_pulse = 0
);

typedef enum logic [2:0] {WAIT_FOR_DATA, AVG, DONE} state_t;
state_t state = WAIT_FOR_DATA;

reg [AVG_SAM_N-1 : 0] avg_cnt = 0;
reg [AVG_SAM_N-1 : 0] prev_avg_cnt = 0;
reg [ADC_N+AVG_SAM_N-1 : 0] avg_accumulator = 0;

always @(posedge i_clk)
begin
    if(i_rst == 1)
    begin
        o_data <= 0;
        avg_cnt <= 0;
        prev_avg_cnt <= 0;
        avg_accumulator <= 0;
        o_data_valid_pulse <= 0;
        state <= WAIT_FOR_DATA;
    end else begin
        case(state)
            WAIT_FOR_DATA:
            begin
                if(i_data_valid_pulse)
                begin
                    avg_accumulator <= avg_accumulator + i_data;
                    state <= AVG;
                    prev_avg_cnt <= avg_cnt;
                    avg_cnt <= avg_cnt + 1;
                end
            end
            
            AVG:
            begin
                state <= DONE;
                if(prev_avg_cnt == { (AVG_SAM_N){1'b1} } && avg_cnt == 0)
                begin
                    o_data <= avg_accumulator[ADC_N+AVG_SAM_N-1 : AVG_SAM_N];
                    avg_accumulator <= 0;
                    o_data_valid_pulse <= 1;
                end
            end
        
            DONE:
            begin 
                state <= WAIT_FOR_DATA;
                o_data_valid_pulse <= 0;            
            end
        endcase
    end
end




endmodule
