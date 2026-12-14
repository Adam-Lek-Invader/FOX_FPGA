`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 15.11.2026 22:14:34
// Design Name: 
// Module Name: sim_FIFO_1del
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


module sim_FIFO_1del(
	input clk,
	output reg done=0
);

reg [7:0] clk_cnt = 0;
always @(posedge clk) if(~done) clk_cnt <= clk_cnt+1;

reg en = 1;
reg [3:0] in_data = 0;
reg [3:0] in_past_data;
wire [3:0] out_data;
FIFO_delay  #(.DATA_BIT_WIDTH(4), .FIFO_LEN(1)) FIFO_del0 (
    .clk(clk),
    .en(en),
    .in_data(in_data),
    .out_data(out_data)
);

always @(posedge clk)
begin
    case(clk_cnt)
        // single element
        5:
		begin
			in_data <= $random; //will appear after 1 clk  
        end
		
		6: 
		begin
			in_past_data <= in_data;
			in_data <= 0; 
        end
		
		7: if(out_data != in_past_data) $stop(1);
		8: if(out_data != 0) $stop(1);
		
		// sequence of elements
		15: in_data <= $random;
		16: begin in_past_data<=in_data; in_data<=$random; end
		17: begin in_past_data<=in_data; in_data<=$random; if(out_data != in_past_data) $stop(1); end
		18: begin in_past_data<=in_data; in_data<=$random; if(out_data != in_past_data) $stop(1); end
		19: begin in_past_data<=in_data; in_data<=$random; if(out_data != in_past_data) $stop(1); end
		20: begin in_past_data<=in_data; in_data<=$random; if(out_data != in_past_data) $stop(1); end
		21: begin in_past_data<=in_data; in_data<=$random; if(out_data != in_past_data) $stop(1); end
		22: begin in_past_data<=in_data; in_data<=0; if(out_data != in_past_data) $stop(1); end
		23: begin if(out_data != in_past_data) $stop(1); end
		24: begin if(out_data != 0) $stop(1); end
		
		// en
		30: begin en<=0; in_data<=$random; end
		31: begin in_past_data<=in_data; in_data<=0; end
		32: begin if(out_data != 0) $stop(1); end
		
		//END
		50: begin done<=1; en<=0; end
    endcase
end



endmodule
