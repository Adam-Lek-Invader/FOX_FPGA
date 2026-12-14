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

module sim_FIFO_3del(
	input clk,
	output reg done=0
);

reg [7:0] clk_cnt = 0;
always @(posedge clk) if(~done) clk_cnt <= clk_cnt+1;

reg en = 1;
reg [3:0] in_data = 0;
reg [3:0] in_past_data [2:0];
wire [3:0] out_data;
FIFO_delay  #(.DATA_BIT_WIDTH(4), .FIFO_LEN(3)) FIFO_del0 (
    .clk(clk),
    .en(en),
    .in_data(in_data),
    .out_data(out_data)
);

always @(posedge clk)
begin
    case(clk_cnt)
        5:
		begin
			in_data <= $random; //will appear after 3 clk  
        end
		
		6: 
		begin
			in_past_data[0] <= in_data;
			in_data <= 0; 
        end
		
		7: if(out_data != 0) $stop(1);
		8: if(out_data != 0) $stop(1);
		9: if(out_data != in_past_data[0]) $stop(1);

		//sequence of 3 numbers
		15: in_data <= $random;
		16: begin in_past_data[0]<=in_data; in_data<=$random; end
		17: begin in_past_data[1]<=in_data; in_data<=$random; end
		18: begin in_past_data[2]<=in_data; in_data<=0; end
		19: if(out_data != in_past_data[0]) $stop(1);
		20: if(out_data != in_past_data[1]) $stop(1);
		21: if(out_data != in_past_data[2]) $stop(1);
		
		
		//END
		50: begin done<=1; en<=0; end
    endcase
end



endmodule
