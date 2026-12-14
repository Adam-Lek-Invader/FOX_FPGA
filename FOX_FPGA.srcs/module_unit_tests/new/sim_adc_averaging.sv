`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02.12.2026 19:35:45
// Design Name: 
// Module Name: sim_adc_averaging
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


module sim_adc_averaging(
    input wire clk,
    output reg done = 0 
);

reg i_rst = 0;
reg i_data_valid_pulse = 0;
reg [11:0] i_data = 0;
wire [11:0] o_data;
wire o_data_valid_pulse;

ADC_averaging #(
    .ADC_N(12),   //bits of ADC measurements
    .AVG_SAM_N(2) //averaging = 2^(AVG_SAM_N) SIM: averaging 4 samples
) ADC_averaging_inst (
    .i_clk(clk),
    .i_rst(i_rst),
    .i_data_valid_pulse(i_data_valid_pulse),
    .i_data(i_data),
    .o_data(o_data),
    .o_data_valid_pulse(o_data_valid_pulse)
);   

reg [13:0] sim_accumulator = 0;
int sim_int;

initial
begin
    
    #10;
    // random tests
    for(int i = 0; i<10; i++)
    begin
        sim_accumulator = 0;
        for(int d = 0; d<4; d++)
        begin
			#30; // wait for module to fully go into WAIT_FOR_DATA state
            i_data = $random;
            sim_accumulator = sim_accumulator + i_data;
            i_data_valid_pulse = 1;
            #10; //wait clk
            i_data_valid_pulse = 0;
        end
		fork
			begin
				wait(o_data_valid_pulse);
				if(sim_accumulator[13:2] != o_data) $stop(1);
			end
			
			begin //timeout
				#30 $stop(1);
			end
		join_any
		disable fork;
    end
	#50;
	
	// test reset
	fork
        begin
            for(int i=0; i<16; i++) begin
                sim_int = $random % 4;
                for(int n=0; n<sim_int; n++) begin
                    i_data = $random;
                    i_data_valid_pulse = 1;
                    #10;
                    i_data_valid_pulse = 0;
                    #30;
                end
                //reset
                i_rst = 1;
                #10;
                i_rst = 0;
                #10;
            end	
        end        
	
        
        begin
            wait(o_data_valid_pulse); 
            $stop(1);
        end
    join_any    
    disable fork;
    
    
    
    
    done = 1;

end

endmodule
