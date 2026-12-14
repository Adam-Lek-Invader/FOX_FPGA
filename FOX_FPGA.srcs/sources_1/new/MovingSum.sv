`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12.11.2026 17:15:50
// Design Name: 
// Module Name: MovingSum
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

parameter N = 12;   //data width of the accumulator (XADC reading)
parameter FIFO_len = 3; //Length of FIFO that the MovingSum module will be used on
parameter ADD_lat = 2;
parameter SUB_lat = 2;
// latancies must be non-zero
// ADDER uses N+FIFO_len+1 on B,S ports
// SUBTRACT uses N+FIFO_len+2 S ports and A usses N+FIFO_len+1, N on B port

module MovingSum(
    input wire in_en,
    input wire in_clk,	//fast clock
	input wire in_new_data_flag, //tell when there is new data to be read and the pipeline to perform operations
	input wire in_rst,
	output reg out_calc_done = 0, //tells when the output is ready, acts as a 1 clk pulse
    input wire [N-1:0] in_data_to_add,
    input wire [N-1:0] in_data_to_subt,
    output reg [N+FIFO_len:0] out_cur_sum = 0,	//current movingSum
    output reg [N+FIFO_len:0] out_prev_sum = 0	//delayed movingSum
);

typedef enum {WAIT_FOR_DATA, ADDING, SUBTRACTING, OUT_READY} state_t;
state_t state = WAIT_FOR_DATA;
reg adder_en = 0;
reg subt_en = 0;
reg [7:0] clk_cnt = 0;

reg [N-1:0] buff_in_data_to_add = 0;
wire [N+FIFO_len+1:0] after_sub;
wire [N-1:0] adder_delayed_to_subt_data;
wire [N+FIFO_len:0] data_after_adder;

always@(posedge in_clk)
begin
    if(in_rst == 1)
    begin
        out_calc_done <= 0;
        out_cur_sum <= 0;
        out_prev_sum <= 0;
        buff_in_data_to_add <= 0;
        adder_en <= 0;
        subt_en <= 0;
        clk_cnt <= 0;
        state <= WAIT_FOR_DATA;
    end else
    if(in_en == 1)
    begin
		//FSM
		case(state)
			WAIT_FOR_DATA:
			begin
				if(in_new_data_flag == 1)
				begin
					out_prev_sum <= out_cur_sum;
					state <= ADDING;
					adder_en <= 1;
					buff_in_data_to_add <= in_data_to_add;
					clk_cnt <= 0;
				end
			end
			
			ADDING:
			begin
				clk_cnt <= clk_cnt+1;
				if(clk_cnt == ADD_lat-1)
				begin
					state <= SUBTRACTING;
					clk_cnt <= 0;
					adder_en <= 0;
					subt_en <= 1;
				end
			end
			
			SUBTRACTING:
			begin
				clk_cnt <= clk_cnt+1;
				if(clk_cnt == SUB_lat-1)
				begin
					state <= OUT_READY;
					clk_cnt <= 0;
					subt_en <= 0;
					//@@ could be added if after_sub is below zero, but it should not be possible, but doing so would decrease universality of this module due to lack of automatic adderSubtract IP bit width change 
				end
			end
			
			OUT_READY:
			begin
			    clk_cnt <= clk_cnt+1;
                case(clk_cnt)
                    1:
			        begin
                        out_cur_sum <= after_sub[N+FIFO_len:0];
    					out_calc_done <= 1;
			        end
			        
			        2:
			        begin
				        out_calc_done <= 0;
				        state <= WAIT_FOR_DATA;
				        clk_cnt <= 0;
			        end
                endcase 
			end
		endcase
   end	
end



//sumer
addsub_movingSum sum0(
    .A(buff_in_data_to_add),
    .B(out_cur_sum),
    .CE(adder_en),
    .CLK(in_clk),
    .S(data_after_adder)
);

//subtracter
sub_movingSum sub0(
    .A(data_after_adder),
    .B(adder_delayed_to_subt_data),
    .CE(subt_en),
    .CLK(in_clk),
    .S(after_sub)
);

//FIFO during adder
FIFO_delay  #(.DATA_BIT_WIDTH(N), .FIFO_LEN(ADD_lat)) FIFO_del_adder (
    .clk(in_clk),
    .en(adder_en),
    .in_data(in_data_to_subt),
    .out_data(adder_delayed_to_subt_data)
);





endmodule
