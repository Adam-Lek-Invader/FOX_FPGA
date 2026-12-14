`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 15.11.2026 16:18:12
// Design Name: 
// Module Name: SIM_TEST_MODULES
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

parameter N_MOVSUM_OUT = 16;

module sim_MovingSum_0(
	input clk,
	output reg done=0
);

reg [9:0] clk_cnt = 0;
always @(posedge clk) clk_cnt <= clk_cnt+1;

reg en = 1;
reg new_data_flag = 0;
reg [11:0] in_data_to_add = 0;
reg [11:0] in_data_to_subt = 0;
wire [N_MOVSUM_OUT-1:0] out_cur_data;
wire [N_MOVSUM_OUT-1:0] out_prev_data;
MovingSum movingSum_0(
    .in_en(en),
    .in_clk(clk),	//fast clock
	.in_new_data_flag(new_data_flag), //tell when there is new data to be read and the pipeline to perform operations
	.out_calc_done(out_calc_done), //tells when the output is ready, acts as a 1 clk pulse
    .in_data_to_add(in_data_to_add),
    .in_data_to_subt(in_data_to_subt),
    .out_cur_sum(out_cur_data),	//current movingSum
    .out_prev_sum(out_prev_data)	//delayed movingSum
);

// for sim checking only
reg [N_MOVSUM_OUT-1:0] expected_cur_sum;
reg [N_MOVSUM_OUT-1:0] expected_prev_sum;

always @(posedge clk)
begin
	if(out_calc_done == 1)
	begin
		if(out_cur_data != expected_cur_sum) $stop(1);
		if(out_prev_data != expected_prev_sum) $stop(1);
	end
end

// timeline of excitations
always @(posedge clk)
begin
    case(clk_cnt)
		// 0 -> 17 -> 0
		1:
		begin
			in_data_to_add <= 17;
			in_data_to_subt <= 0;
			new_data_flag <= 1;
			expected_cur_sum <= 17;
			expected_prev_sum <= 0;
		end
		2: new_data_flag <= 0;
		
		10:
		begin
			in_data_to_add <= 0;
			in_data_to_subt <= 17;
			new_data_flag <= 1;
			expected_cur_sum <= 0;
			expected_prev_sum <= 17;
		end
		11: new_data_flag <= 0;
		
		// 0 -> 13 -> 30 -> 0 with also subtracting
		20:
		begin
			in_data_to_add <= 16;
			in_data_to_subt <= 3;
			new_data_flag <= 1;
			expected_cur_sum <= 13;
			expected_prev_sum <= 0;
		end
		21: new_data_flag <= 0;
		
		30:
		begin
			in_data_to_add <= 27;	//+27-10 = +17
			in_data_to_subt <= 10;
			new_data_flag <= 1;
			expected_cur_sum <= 30;
			expected_prev_sum <= 13;
		end
		31: new_data_flag <= 0;
		
		40:
		begin
			in_data_to_add <= 10;
			in_data_to_subt <= 40;
			new_data_flag <= 1;
			expected_cur_sum <= 0;
			expected_prev_sum <= 30;
		end
		41: new_data_flag <= 0;
		
			
			
			

		//END
		100: begin done<=1; en<=0; end
    endcase
end



endmodule
