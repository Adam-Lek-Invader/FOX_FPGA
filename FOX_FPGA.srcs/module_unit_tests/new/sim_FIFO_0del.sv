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


module sim_FIFO_0del(
	input clk,
	output reg done=0
);

reg [7:0] clk_cnt = 0;
always @(posedge clk) if(~done) clk_cnt <= clk_cnt + 1;

reg en = 1;
reg [3:0] in_data = 0;
wire [3:0] out_data;

FIFO_delay  #(.DATA_BIT_WIDTH(4), .FIFO_LEN(0)) FIFO_del0 (
    .clk(clk),
    .en(en),
    .in_data(in_data),
    .out_data(out_data)
);

always @(posedge clk)
begin
    if(~done)
    begin
        case (clk_cnt)
            5:
            begin
                in_data <= $random;
            end
            
            6: 
            begin
                if(out_data != in_data) $stop(1);
                in_data <= 0;
            end
            
            8: en <= 0;
            9: in_data <= $random;
            10: if(out_data != 0) $stop(1);
            
            12: done <= 1;
        endcase
    end    
end

endmodule
