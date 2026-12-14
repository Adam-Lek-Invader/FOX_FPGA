`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03.12.2026 09:54:09
// Design Name: 
// Module Name: sim_adc_readingsFusion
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


module sim_adc_readingsFusion(
    input wire clk,
    output reg done = 0
);

reg i_rst = 0, i_read_valid = 0;
reg [11:0] i_ADC1 = 0, i_ADC2 = 0, i_ADC3 = 0;
wire [11:0] o_FusedReadings;
wire o_data_valid_pulse, o_ADC_ERROR;

DiodeReadingsFusion ADC_ReadingFusion_inst (
    .i_clk(clk),
    .i_rst(i_rst),
    .i_read_valid(i_read_valid),
    .i_ADC1(i_ADC1), //12b
    .i_ADC2(i_ADC2), //12b
    .i_ADC3(i_ADC3), //12b
    .o_FusedReadings(o_FusedReadings), //12b
    .o_data_valid_pulse(o_data_valid_pulse),
    .o_ADC_ERROR(o_ADC_ERROR)
);

//ADC_ReadingFusion_inst.division_state_t division_state = ADC_ReadingFusion_inst.division_state;
reg [11:0] expected_fused = 0;

initial
begin
    #10;
    if(o_data_valid_pulse) $stop(1);
    if(o_ADC_ERROR) $stop(1);
    
    // check 2 similar measurements first
    {i_ADC1, i_ADC2, i_ADC3} = {12'd2000, 12'd2010, 12'd3000}; 
    expected_fused = 12'd2005;
    fork
        begin
            i_read_valid = 1;
            #10;
            i_read_valid = 0;
            wait(o_data_valid_pulse);
            if(o_ADC_ERROR) $stop(1);
            if(o_FusedReadings != expected_fused) $stop(1);    
        end
        
        begin
            //timeout about 50clk cycles
            #50_0;
            $stop(1);
        end
    join_any
    disable fork;
    #40;
    
    // check 2 similar measurements second
    {i_ADC1, i_ADC2, i_ADC3} = {12'd1000, 12'd2010, 12'd1010}; 
    expected_fused = 12'd1005;
    fork
        begin
            i_read_valid = 1;
            #10;
            i_read_valid = 0;
            wait(o_data_valid_pulse);
            if(o_ADC_ERROR) $stop(1);
            if(o_FusedReadings != expected_fused) $stop(1);    
        end
        
        begin
            //timeout about 50clk cycles
            #50_0;
            $stop(1);
        end
    join_any
    disable fork;
    #40;
    
    // check 3 similar measurements
    {i_ADC1, i_ADC2, i_ADC3} = {12'd2990, 12'd3010, 12'd3030}; 
    expected_fused = 12'd3010;
    fork
        begin
            i_read_valid = 1;
            #10;
            i_read_valid = 0;
            wait(o_data_valid_pulse);
            if(o_ADC_ERROR) $stop(1);
            if(o_FusedReadings != expected_fused) $stop(1);    
        end
        
        begin
            //timeout about 50clk cycles
            #50_0;
            $stop(1);
        end
    join_any
    disable fork;
    #40;
    
    // check ERROR and ERROR rst
    {i_ADC1, i_ADC2, i_ADC3} = {12'd1000, 12'd3000, 12'd2000};
    fork
        begin
            i_read_valid = 1;
            #10;
            i_read_valid = 0;
            wait(o_ADC_ERROR);
            #10 i_rst = 1;
            #10 i_rst = 0;
            #10 if(o_ADC_ERROR) $stop(1);
        end
        
        begin
            //timeout about 50clk cycles
            #50_0;
            $stop(1);
        end
        
        begin
            //check if module does not return valid
            wait(o_data_valid_pulse);
            $stop(1);
        end
    join_any
    disable fork;
    
    
    done = 1;
    
end

endmodule
