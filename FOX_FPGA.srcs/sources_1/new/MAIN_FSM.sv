`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.11.2026 15:54:00
// Design Name: 
// Module Name: MAIN_FSM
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


module MAIN_FSM #(
    parameter CALIBRATION_CLK_PRE = 100_000_000_0,
	parameter TIME_LSB_PRE = 1000_000	//10ns * 1000 * 1000 = 10ms
)
(
    input i_clk,
    input i_flareDetectPulse,
    input [11:0] i_temp_data,
    input i_ADC_EOS,
    
    output reg en_flareDetect = 0,
    output reg en_ADC = 1,
    output reg en_flareFade = 0,
    output reg rst_sub = 0,
	
	output reg [3:0] DEBUG_LEDS = 0,
	output wire [1:0] cur_state,
    
    //CAN Wrapper interface
    output reg CAN_TX_valid = 0,
    output reg [63:0] CAN_TX_data = 0,
    output reg [3:0] CAN_TX_data_len = 0,
    output reg [10:0] CAN_TX_ID = 0,
    output reg CAN_RST = 0,
    
    input wire CAN_RX_new,
    input wire [63:0] CAN_RX_data,
    input wire [3:0] CAN_RX_data_len,
    input wire [10:0] CAN_RX_ID,
    input wire CAN_module_ready,
    input wire CAN_ERROR
);

typedef enum logic [1:0] {CALIBRATION, IDLE, FLARE, SHUTDOWN} FSM_state_t;
FSM_state_t FSM_state = CALIBRATION;
FSM_state_t  prev_FSM_state = SHUTDOWN;
reg ch_s_flag=0, ch_s_cmd_flag=0;
FSM_state_t ch_state_internal, ch_state_cmd; //next states from 2 sources
assign cur_state = FSM_state;

//CAN from internal FSM
reg wantToTX = 0;
reg [63:0] CAN_TX_data_internal = 0;
reg [3:0] CAN_TX_data_len_internal = 0;
reg [10:0] CAN_TX_ID_internal = 0;

//other regs
reg [11:0] temp_data = 0;
reg flag_flareDetected = 0;
reg [$clog2(TIME_LSB_PRE)-1:0] timeReg = 0;	//(100MHz <=> 10ns) for SCET reg to increase 
reg [31:0] SCET = 0; //32b LSB is 10ms

//CALIBRATION
reg [$clog2(CALIBRATION_CLK_PRE)-1:0] calib_clk_cnt;


always @(posedge i_clk)
begin
	//State subroutine
	prev_FSM_state <= FSM_state;
	if(ch_s_cmd_flag) FSM_state <= ch_state_cmd;
	else if(ch_s_flag) FSM_state <= ch_state_internal;
	if(ch_s_cmd_flag || ch_s_flag) begin
		ch_s_cmd_flag <= 0;
		ch_s_flag <= 0;
	end

	//CMD subroutine
    if(CAN_RX_new) begin
        case(CAN_RX_ID)
            11'h05: begin //CMDS
				case(CAN_RX_data[15:0])
					{8'd0, 8'd0}: begin //CMD_GOTO_CAL
						ch_state_cmd <= CALIBRATION;
						ch_s_cmd_flag <= 1;
					end

					{8'd0, 8'd1}: begin //CMD_GOTO_IDLE
						ch_state_cmd <= IDLE;
						ch_s_cmd_flag <= 1;
					end
					
					{8'd0, 8'd2}: begin //CMD_GOTO_FLARE
						ch_state_cmd <= FLARE;
						ch_s_cmd_flag <= 1;
					end
					
					{8'd0, 8'd3}: begin //CMD_SHUTDOWN
						ch_state_cmd <= SHUTDOWN;
						ch_s_cmd_flag <= 1;
					end
					
					{8'd0, 8'd4}: begin //CMD_RESET_FSM
						SCET <= 0;
						timeReg <= 0;
						ch_state_cmd <= CALIBRATION;
						ch_s_cmd_flag <= 1;
						CAN_RST <= 1;
						prev_FSM_state = SHUTDOWN;
					end
					
					{8'd2, 8'd5}: begin //CMD_REQ_TM
						CAN_TX_data[63:56] <= {5'd0, flag_flareDetected, FSM_state}; //0
						CAN_TX_data[55:40] <= {4'd0, temp_data}; //1-2
						CAN_TX_data[39:32] <= 0; //3
						CAN_TX_data[31:0] <= SCET;
						CAN_TX_data_len <= 8;
						CAN_TX_ID <= 0;
						CAN_TX_valid <= 1;
					end	
				endcase
			end
			
			0: begin //show 4 last bits of CAN RX
				DEBUG_LEDS <= CAN_RX_data[3:0];
			end
		
        endcase
    end else if(wantToTX) begin
		wantToTX <= 0;
		CAN_TX_data <= CAN_TX_data_internal;
		CAN_TX_data_len <= CAN_TX_data_len_internal;
		CAN_TX_ID <= CAN_TX_ID_internal;
		CAN_TX_valid <= 1;
	end
	
	//pulse generation
	if(CAN_TX_valid) CAN_TX_valid <= 0;
	if(CAN_RST) CAN_RST <= 0;
	
	//TEMP subroutine
	if(i_ADC_EOS) begin
        temp_data <= i_temp_data;
    end
	
	//TIME subroutine
	timeReg <= timeReg + 1;
	if(timeReg == (TIME_LSB_PRE-1)) begin
		timeReg <= 0;
		SCET <= SCET + 1;
	end
	
	//FSM
    case(FSM_state)
        CALIBRATION: begin
            if(prev_FSM_state != CALIBRATION) begin
                rst_sub <= 1;
                calib_clk_cnt <= 0;
            end else begin
                rst_sub <= 0;
                calib_clk_cnt <= calib_clk_cnt+1;
            end
                        
            en_flareDetect <= 0;
            en_ADC <= 1;
            en_flareFade <= 0;
            
            if(calib_clk_cnt == CALIBRATION_CLK_PRE) begin 
				ch_s_flag <= 1;
				ch_state_internal <= IDLE;
			end
        end
        
        IDLE: begin
            en_flareDetect <= 1;
            en_ADC <= 1;
            en_flareFade <= 0;
            
            if(i_flareDetectPulse) begin
				flag_flareDetected <= 1;
                ch_s_flag <= 1;
				ch_state_internal <= FLARE;
                // send CAN command to internla queue
                wantToTX <= 1;
                {CAN_TX_data_internal, CAN_TX_data_len_internal, CAN_TX_ID_internal} <= {64'h73_6B_69_62_69_64_69, 4'd7, 11'd111};
            end
        end
		
		FLARE: begin
			
		end
		
    
    
    endcase
end

endmodule
