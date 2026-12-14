`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 27.11.2026 14:39:17
// Design Name: 
// Module Name: DiodeReadingsFusion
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


module DiodeReadingsFusion #(
    parameter MUL_UPP_P_N = 21,
    parameter MUL_LOW_P_N = 20,
    parameter MUL_LAT = 3,
    parameter CLK_CNT_N = 2 // 2^(CLK_CNT_N) > MUL_LAT  must be big enough for multiplier latancy
)
(
    input i_clk,
    input i_rst,
    input i_read_valid,
    input [11:0] i_ADC1,
    input [11:0] i_ADC2,
    input [11:0] i_ADC3,
    output reg [11:0] o_FusedReadings = 0,
    output reg o_data_valid_pulse = 0,
    output reg o_ADC_ERROR = 0
);

typedef enum logic [2:0] {WAIT_FOR_DATA, MULTIPLY, COMPARISON_WITH_BOUNDS, COMPARISON_CNT, DIVIDING, DONE} state_t;
state_t state = WAIT_FOR_DATA;

typedef enum logic [2:0] {ACCUMULATE, DIVIDING_3_NOW, DIVIDING_2_NOW} division_state_t;
division_state_t division_state = ACCUMULATE;

reg [13:0] ADC_accumulator = 0; //ADC1+ADC2+ADC3 or ADCX+ADCY
reg [11:0] ADC_read_buff [2:0];

//Mult
reg mul_en = 0;
wire [MUL_LOW_P_N-1 : 0] w_adc_lower_bound [2:0];
wire [MUL_UPP_P_N-1 : 0] w_adc_upper_bound [2:0];
reg [CLK_CNT_N-1 : 0] clk_cnt = 0;

// comparison
reg [2:0] comp_good = 0;
reg [1:0] comp_good_cnt = 0;

// division
wire w_div_rx_valid;
reg div_en = 0;
reg div_tx_valid = 0;
wire [23:0] w_div_res;
reg [11:0] div_res_buff = 0;


always @(posedge i_clk)
begin
    if(i_rst == 1)
    begin
        state = WAIT_FOR_DATA;
        o_ADC_ERROR <= 0;
        o_data_valid_pulse <= 0;
        o_FusedReadings <= 0;
        
        mul_en <= 0;
        div_en <= 0;
    end else begin
        case(state)
            WAIT_FOR_DATA:
            begin 
                if(i_read_valid)
                begin
                    ADC_read_buff <= {i_ADC1, i_ADC2, i_ADC3};
                    state <= MULTIPLY;
                    mul_en <= 1;
                    clk_cnt <= 1;
                end
            end

            MULTIPLY:
            begin
                clk_cnt <= clk_cnt + 1;
                if(clk_cnt == MUL_LAT)
                begin
                    mul_en <= 0;
                    state <= COMPARISON_WITH_BOUNDS;
                end
            end
            
            COMPARISON_WITH_BOUNDS:
            begin
				//comp with upper bound has ADC_N+1 bits, with lower has ADC_N bits
                comp_good[0] <= (w_adc_lower_bound[0][MUL_LOW_P_N-1:MUL_LOW_P_N-12] <= ADC_read_buff[1]) //12b comp 
                    && ({1'b0, ADC_read_buff[1]} <= w_adc_upper_bound[0][MUL_UPP_P_N-1:MUL_UPP_P_N-13]);	//13b comp
                comp_good[1] <= (w_adc_lower_bound[1][MUL_LOW_P_N-1:MUL_LOW_P_N-12] <= ADC_read_buff[2]) 
                    && ({1'b0, ADC_read_buff[2]} <= w_adc_upper_bound[1][MUL_UPP_P_N-1:MUL_UPP_P_N-13]);
                comp_good[2] <= (w_adc_lower_bound[2][MUL_LOW_P_N-1:MUL_LOW_P_N-12] <= ADC_read_buff[0]) 
                    && ({1'b0, ADC_read_buff[0]} <= w_adc_upper_bound[2][MUL_UPP_P_N-1:MUL_UPP_P_N-13]);                            
                state <= COMPARISON_CNT;    
            end
            
            COMPARISON_CNT:
            begin
                comp_good_cnt <= comp_good[2]+comp_good[1]+comp_good[0];
                state <= DIVIDING;
                division_state <= ACCUMULATE;
            end
            
            DIVIDING:
            begin
                case(division_state)
                    ACCUMULATE:
                    begin
                        if(comp_good_cnt == 3 || comp_good_cnt == 2) begin
                            ADC_accumulator <= ADC_read_buff[2]+ADC_read_buff[1]+ADC_read_buff[0];
                            division_state <= DIVIDING_3_NOW;
                        end else if(comp_good_cnt == 1) begin
                            division_state <= DIVIDING_2_NOW;
                            case(comp_good)
                                3'b100: ADC_accumulator<=ADC_read_buff[2]+ADC_read_buff[0];
                                3'b010: ADC_accumulator<=ADC_read_buff[1]+ADC_read_buff[2];
                                3'b001: ADC_accumulator<=ADC_read_buff[0]+ADC_read_buff[1];
                            endcase
                        end else begin
                            // ERROR, just return to 1. state for next data and raise flag
                            o_ADC_ERROR <= 1;
                            state <= WAIT_FOR_DATA;
                        end
                    end
                    
                    DIVIDING_2_NOW:
                    begin
                        o_FusedReadings <= ADC_accumulator[12:1];
                        o_data_valid_pulse <= 1;
                        state <= DONE;
                    end
                        
                    DIVIDING_3_NOW:
                    begin
                        if(~w_div_rx_valid && ~div_en) begin
                            //first entering this state, need to enable divider
                            div_en <= 1;
                            div_tx_valid <= 1;
                        end else if(~w_div_rx_valid && div_en) begin
                            // turn off tx valid signal
                            div_tx_valid  <= 0;
                        end else if(w_div_rx_valid) begin
                            div_en <= 0;
                            o_FusedReadings <= w_div_res[19:8];
                            o_data_valid_pulse <= 1;
                            state <= DONE;
                        end
                    end
                endcase
            end
            
            DONE:
            begin
                o_data_valid_pulse <= 0;
                state <= WAIT_FOR_DATA;
            end    
        endcase
    end
end

// instance multipliers for comparison bounds
genvar mul_i;
generate
    for(mul_i=0; mul_i<3; mul_i++)
    gen_mults :
    begin
        ADCReadingFusion_mult_lowerBound mult_lower_bound(
            .CE(mul_en),
            .CLK(i_clk),
            .A(ADC_read_buff[mul_i]),
            .P(w_adc_lower_bound[mul_i])
        );
        DiodeReadingsFusion_mult_upperBound mult_upper_bound(
            .CE(mul_en),
            .CLK(i_clk),
            .A(ADC_read_buff[mul_i]),
            .P(w_adc_upper_bound[mul_i])
        );
    end
endgenerate

// instance of divide by 3
ADCReadingFusion_Divider divider_by_three(
    .aclk(i_clk),
    .aclken(div_en),
    
    .s_axis_dividend_tdata( {2'd0 , ADC_accumulator} ), //[15:0] y in y/x
    .s_axis_dividend_tvalid(div_tx_valid),
    
    .s_axis_divisor_tdata(8'd3), //[7:0] x in y/x
    .s_axis_divisor_tvalid(div_tx_valid),
    
    .m_axis_dout_tdata(w_div_res),   //[23:0]
    .m_axis_dout_tuser(),   
    .m_axis_dout_tvalid(w_div_rx_valid)
);

endmodule
