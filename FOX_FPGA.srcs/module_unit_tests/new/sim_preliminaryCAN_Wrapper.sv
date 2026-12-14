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

module sim_preliminaryCAN_Wrapper(
	input clk,
	output reg done=0
);

//CAN Wrapper inputs
reg i_rst_CAN=0, i_TX_valid=0, i_CAN_RX=1;
reg [10:0] i_ID = 0;
reg [3:0] i_TX_data_len = 0;
reg [63:0] i_data_TX = 0;
//CAN Wrapper outputs
wire [10:0] o_ID;
wire [3:0] o_RX_data_len;
wire [63:0] o_data_RX;
wire o_new_RX, o_ack, o_CAN_TX, o_module_ready, CAN_ERROR;

CAN_wrapper CAN_wrapper_inst (
    .i_clk(clk),
    .i_rst_CAN(i_rst_CAN), //pulse that resets CAN_top module and starts RESET_MODE
    .i_TX_valid(i_TX_valid), //flag that tells if there is valid data to be written into TX buffer and transmitted, need to be active as long as o_ack was not send
    .i_TX_data_len(i_TX_data_len),
    
    .i_ID(i_ID), //11b ID to be transmitted
    .i_data_TX(i_data_TX), //64b data to be transmitted
    .o_ID(o_ID), //11b incoming ID
    .o_data_RX(o_data_RX), //64b incoming DATA
    .o_RX_data_len(o_RX_data_len),
    .o_new_RX(o_new_RX), //pulse that new RX data nad ID is available to be read
    .o_ack(o_ack),    //Data was transmitted
    .i_CAN_RX(i_CAN_RX),    //GPIO pin for CAN
    .o_CAN_TX(o_CAN_TX),  //GPIO pin for CAN
    
    .o_module_ready(o_module_ready), //tells if module is ready to work
    .CAN_ERROR(CAN_ERROR) //tells if there is some error with CAN_top
);

wire CAN_STATE = CAN_wrapper_inst.CAN_STATE;
wire [3:0] config_mode_state = CAN_wrapper_inst.config_mode_state;
wire [3:0] nominal_mode_state = CAN_wrapper_inst.nominal_mode_state;

task automatic check_frame_from_CAN (
	input clk,
	input [10:0] exp_ID,
	input int exp_data_len,
	input [63:0] exp_data,
	input CAN_TX
	);
	
	localparam T = 1000; //#ns between each bit (1Mb/s = 1us = 1000ns)
	localparam dt = 10;	//ns for a clk, (100MHz = 10ns)
	localparam T_sam = 500; //ns during T when should it be sampled
	// task states
	localparam BEFORE_DATA = 0;
	localparam DATA = 1;
	localparam AFTER_DATA = 2;
	reg [1:0] state = BEFORE_DATA;
	
	int bit_cnt = 0;
	int same_polarity_cnt = 0;
	reg cur_polarity = 0;
	int clk_cnt = 0;
	
	//CAN data
	int bit_stuffing_cnt = 0; //after 5 consecutive same bits, except for CRC delimiter, ACK field and EOF
	reg [10:0] id;
	reg RTE;
	reg [3:0] DLC; //data length code
	reg [63:0] data;
	reg [14:0] CRC;
	reg CRC_Delimeter; //must be recesive (1)
	reg ACK_slot; //Transmitter sends recessive (1) and any receiver can assert a dominant (0)
	reg ACK_elimeter; //Must be recessive (1)
	reg [6:0] EOF; //Must be recessive (1)
	reg [2:0] IFS; //Must be recessive (1)
	
	while(1) begin
		#T_sam;
		// polarity check
		if(CAN_TX == cur_polarity && state != AFTER_DATA) begin
			same_polarity_cnt = same_polarity_cnt + 1;
			if(same_polarity_cnt == 5) begin
				bit_stuffing_cnt = bit_stuffing_cnt + 1;
				same_polarity_cnt = 0;
				#(T-T_sam);
			end
		end else begin
			same_polarity_cnt = 0;
			cur_polarity = CAN_TX;
		end
		
		//Rest of Packet
		if(bit_cnt == 0 && CAN_TX) $stop(1);	//first bit must be 0
		if(bit_cnt >= 1 && bit_cnt <= 11) id[10-1-bit_cnt] = CAN_TX;
		if(bit_cnt == 12) RTE = CAN_TX;
		if(bit_cnt == 13 && CAN_TX) $stop(1); //must be 0 for base format
		if(bit_cnt >= 15 && bit_cnt <= 18) DLC[18-bit_cnt] = CAN_TX;
		if(bit_cnt >= 19 && (bit_cnt-19) < DLC*8) data[63-bit_cnt+19] = CAN_TX; 
		if((bit_cnt-19) >= DLC*8 && bit_cnt <= DLC*8 + 15) CRC[19-bit_cnt+13] = CAN_TX;
		
		break;
		
		bit_cnt = bit_cnt+1;
		#(T-T_sam);
	end
	
	
endtask


initial
begin
	// test if Config will end (not necessarily successfully)
	wait(o_module_ready);
	if(CAN_ERROR) $stop(1);
	
	// 1B packet
	i_TX_data_len = 1;
	i_data_TX = 64'h0000_0000_0000_FFFF;
	i_ID = 13;
	force i_CAN_RX = o_CAN_TX; // loopbakc
	i_TX_valid = 1;
	
	// wait for data to be copied into regs
    wait(~o_module_ready);
    i_TX_valid = 0;
    

    
    
end

endmodule
