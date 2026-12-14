`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 24.11.2026 20:54:27
// Design Name: 
// Module Name: CAN_wrapper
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


module CAN_wrapper #(
    parameter HW_RST_N = 3 //waits 2^HW_RST_N-1 clks for CAN_top to reset itself
)
(
    input wire i_clk,
    input wire i_rst_CAN, //pulse that resets CAN_top module and starts RESET_MODE
    input wire i_TX_valid, //flag that tells if there is valid data to be written into TX buffer and transmitted, need to be active as long as o_ack was not send
    
    input wire [3:0] i_TX_data_len,
    input wire [10:0] i_ID, // ID to be transmitted
    input wire [63:0] i_data_TX, // data to be transmitted
    output reg [10:0] o_ID = 0, // incoming ID
    output reg [3:0] o_RX_data_len = 0,
    output reg [63:0] o_data_RX = 0, //incoming DATA
    output reg o_new_RX = 0, //pulse that new RX data nad ID is available to be read
    output reg o_ack = 0,    //Data was transmitted
    input wire i_CAN_RX,    //GPIO pin for CAN
    output wire o_CAN_TX,  //GPIO pin for CAN
    
    output wire o_module_ready, //tells if module is ready to work
    output reg CAN_ERROR = 0 //tells if there is some error with CAN_top
);

typedef enum logic [0:0] {RESETING_CAN_CONFIG, NOMINAL_STATE} CAN_state_t;
typedef enum logic [3:0] {WAIT_HW_RST_HIGH, WAIT_HW_RST_LOW, MODE_REG, ACC_CODE, ACC_MASK, BUS_TIME_REG0, BUS_TIME_REG1, CLK_DIVIDER} config_seq_state_t;
typedef enum logic [3:0] {RESET_DISABLE, STATUS_CHECK, RX_READ, TX_WRITE, COMMAND} nominal_seq_states_t;

CAN_state_t CAN_STATE = RESETING_CAN_CONFIG;
nominal_seq_states_t nominal_mode_state = STATUS_CHECK;
nominal_seq_states_t prev_nominal_mode_state = STATUS_CHECK;
config_seq_state_t config_mode_state = WAIT_HW_RST_HIGH;
reg wait_for_ack = 0; //after data is available for wishbone this flag helps for waiting for wishbone to talk back
reg is_transmitting = 1; 
reg is_TX_buffer_available = 0; //reg for registering if TX_buff from CAN_top is available
reg is_TX_message_in_buffer = 0; //reg to know if TX message was already written into CAN_top TX_buff
reg is_RX_message_available = 0; //reg for registering if there is a message inside RX FIFO
reg [6:0] RX_TX_buff_cnt_MSB = 0, RX_TX_buff_cnt_LSB  = 0; //helper reg
reg [HW_RST_N-1:0] wait_for_hardware_reset_cnt = 0; //for wiat for HW reset of CAN_top


//CAN top
reg wb_rst=0, wb_cyc=0, wb_stb=0, wb_we = 0;
reg [7:0] wb_dat_i = 0, wb_adr = 0;
wire [7:0] wb_dat_o;
wire wb_ack;


always @(posedge i_clk)
begin
    if(i_rst_CAN == 1) begin
        CAN_STATE <= RESETING_CAN_CONFIG;
        config_mode_state <= WAIT_HW_RST_HIGH;
        wait_for_hardware_reset_cnt <= 0;
        wait_for_ack <= 0;
        wb_rst <= 1;
        wb_we <= 0;
        is_transmitting <= 1; //to slow down o_module_ready after change of state to nominal
        is_TX_buffer_available <= 0;
        is_RX_message_available <= 0;
        is_TX_message_in_buffer <= 0;
    end else begin
        // CONFIG =======================================
        case(CAN_STATE)
        RESETING_CAN_CONFIG:
        begin
            case(config_mode_state)
                WAIT_HW_RST_HIGH:
                begin
                    wait_for_hardware_reset_cnt <= wait_for_hardware_reset_cnt + 1;
                    if(wait_for_hardware_reset_cnt == {(HW_RST_N){1'b1}}) begin
                        wb_rst <= 0;
                        config_mode_state <= WAIT_HW_RST_LOW;
                        wait_for_hardware_reset_cnt <= 0;
                    end else wb_rst <= 1;
                end
                
                WAIT_HW_RST_LOW:
                begin
                    wait_for_hardware_reset_cnt <= wait_for_hardware_reset_cnt + 1;
                    if(wait_for_hardware_reset_cnt == {(HW_RST_N){1'b1}})
                    begin
                        config_mode_state <= MODE_REG;
                    end
                end
                
                MODE_REG:
                begin
                    if(wait_for_ack == 0)
                    begin
                        wb_adr <= 0;
                        wb_dat_i <= 8'b00_00_00_01;
                        {wb_cyc, wb_stb, wb_we} <= 3'b111;
                        wait_for_ack <= 1;
                    end else begin
                        if(wb_ack == 1)
                        begin
                            wait_for_ack <= 0;
                            {wb_cyc, wb_stb, wb_we} <= 0;
                            config_mode_state <= ACC_CODE;
                        end
                    end                                        
                end 
                
                ACC_CODE:
                begin
                    if(wait_for_ack == 0)
                    begin
                        wb_adr <= 4;
                        wb_dat_i <= 8'b00_00_00_00;
                        {wb_cyc, wb_stb, wb_we} <= 3'b111;
                        wait_for_ack <= 1;
                    end else begin
                        if(wb_ack == 1)
                        begin
                            wait_for_ack <= 0;
                            {wb_cyc, wb_stb, wb_we} <= 0;
                            config_mode_state <= ACC_MASK;
                        end
                    end  
                end 
                
                ACC_MASK:
                begin
                    if(wait_for_ack == 0)
                    begin
                        wb_adr <= 5;
                        wb_dat_i <= 8'b11_11_11_11;
                        {wb_cyc, wb_stb, wb_we} <= 3'b111;
                        wait_for_ack <= 1;
                    end else begin
                        if(wb_ack == 1)
                        begin
                            wait_for_ack <= 0;
                            {wb_cyc, wb_stb, wb_we} <= 0;
                            config_mode_state <= BUS_TIME_REG0;
                        end
                    end  
                end
                
                BUS_TIME_REG0:
                // [7:6] Synchronization jump width (SJW = value + 1)
                // [5:0] Baud rate prescaler (BRP = value + 1) 
                begin
                    if(wait_for_ack == 0)
                    begin
                        wb_adr <= 6;
                        wb_dat_i <= 8'b00_00_01_00;
                        {wb_cyc, wb_stb, wb_we} <= 3'b111;
                        wait_for_ack <= 1;
                    end else begin
                        if(wb_ack == 1)
                        begin
                            wait_for_ack <= 0;
                            {wb_cyc, wb_stb, wb_we} <= 0;
                            config_mode_state <= BUS_TIME_REG1;
                        end
                    end  
                end
                
                BUS_TIME_REG1:
                // [7] Sample bus 3 times (1) or once (0) at sample point
                // [6:4] Phase segment 2 length (TSEG2 = value + 1)
                // [3:0] Phase segment 1 length (TSEG1 = value + 1) 
                begin
                    if(wait_for_ack == 0)
                    begin
                        wb_adr <= 7;
                        wb_dat_i <= 8'b00_01_01_10;
                        {wb_cyc, wb_stb, wb_we} <= 3'b111;
                        wait_for_ack <= 1;
                    end else begin
                        if(wb_ack == 1)
                        begin
                            wait_for_ack <= 0;
                            {wb_cyc, wb_stb, wb_we} <= 0;
                            config_mode_state <= CLK_DIVIDER;
                        end
                    end  
                end
                 
                CLK_DIVIDER:
                begin
                    if(wait_for_ack == 0)
                    begin
                        wb_adr <= 31;
                        wb_dat_i <= 8'b00_00_10_00;
                        {wb_cyc, wb_stb, wb_we} <= 3'b111;
                        wait_for_ack <= 1;
                    end else begin
                        if(wb_ack == 1)
                        begin
                            wait_for_ack <= 0;
                            {wb_cyc, wb_stb, wb_we} <= 0;;
                            CAN_STATE <= NOMINAL_STATE;
                            nominal_mode_state <= RESET_DISABLE;
                        end
                    end  
                end
            endcase
        end        
        // NOMINAL_STATE ======================================
        NOMINAL_STATE:
        begin
            case(nominal_mode_state)
                // turns down reset_mode
                RESET_DISABLE:
                begin
                    prev_nominal_mode_state <= RESET_DISABLE;
                    if(wait_for_ack == 0 && wb_ack == 0) begin
                        wb_adr <= 0;
                        wb_dat_i <= 8'b00_00_00_00;
                        {wb_cyc, wb_stb, wb_we} <= 3'b111;
                        wait_for_ack <= 1;
                    end else if(wb_ack == 1) begin
                        wait_for_ack <= 0;
                        {wb_cyc, wb_stb, wb_we} <= 0;
                        nominal_mode_state <= STATUS_CHECK;
                    end
                end
                
                STATUS_CHECK:
                // Checks status, if error, if sending, if sth received
                begin
                    prev_nominal_mode_state <= STATUS_CHECK;
                    if(wait_for_ack == 0 && wb_ack == 0) begin
                        wb_adr <= 2;
                        wb_dat_i <= 0;
                        {wb_cyc, wb_stb, wb_we} <= 3'b110;
                        wait_for_ack <= 1;
                    end else if(wb_ack == 1) begin
                            wait_for_ack <= 0;
                            {wb_cyc, wb_stb, wb_we} <= 0;
                            CAN_ERROR <= wb_dat_o[7] || wb_dat_o[6] || wb_dat_o[1];
                            is_transmitting <= wb_dat_o[5];
                            is_TX_buffer_available <= wb_dat_o[2];
                            is_RX_message_available <= wb_dat_o[0];
                            nominal_mode_state <= RX_READ;
                    end
                end
                
                RX_READ:
                // Read RX buffer if there is a message in RX FIFO and updates RX FIFO
                begin
                    if(is_RX_message_available) begin
                        prev_nominal_mode_state <= RX_READ;
                        if(wait_for_ack == 0) begin
                            wb_adr <= 20;
                            wb_dat_i <= 0;
                            {wb_cyc, wb_stb, wb_we} <= 3'b110;
                            wait_for_ack <= 1;
                            RX_TX_buff_cnt_MSB <= 7;
                            RX_TX_buff_cnt_LSB <= 0;		
                        end else begin
                            if(wb_ack == 1) begin
                                // END READ RX
                                if(wb_adr == 29) begin
                                    nominal_mode_state <= TX_WRITE;
                                    {wb_cyc, wb_stb, wb_we} <= 0;
                                    wait_for_ack <= 0;		
                                end else begin // BUFFER RX and NEXT RX ADDRES
                                    wb_adr <= wb_adr + 1;
                                    RX_TX_buff_cnt_MSB <= RX_TX_buff_cnt_MSB + 8;
                                    RX_TX_buff_cnt_LSB <= RX_TX_buff_cnt_LSB + 8;
                                    case(wb_adr) //one address late
                                        20: o_ID[10:3] <= wb_dat_o;
                                        21: o_ID[2:0] <= wb_dat_o[7:5];
                                        22: o_data_RX[63:56] <= wb_dat_o;
                                        23: o_data_RX[55:48] <= wb_dat_o;
                                        24: o_data_RX[47:40] <= wb_dat_o;
                                        25: o_data_RX[39:32] <= wb_dat_o;
                                        26: o_data_RX[31:24] <= wb_dat_o;
                                        27: o_data_RX[23:16] <= wb_dat_o;
                                        28: o_data_RX[15:8] <= wb_dat_o;
                                        29: o_data_RX[7:0] <= wb_dat_o;
                                    endcase
                                end
                            end
                        end 
                    end else begin 
                        // if there is no RX message to read
                        nominal_mode_state <= TX_WRITE;
                        prev_nominal_mode_state <= RX_READ;
                    end                     
                end
				
				TX_WRITE:
				// Write to TX buffer is available when ... and this state doesnot command TX transmittion start
				begin
				    if(i_TX_valid && is_TX_buffer_available) begin
                        prev_nominal_mode_state <= TX_WRITE;
                        if(wait_for_ack == 0 && prev_nominal_mode_state == RX_READ)
                        begin
                            wb_adr <= 10;
                            wb_dat_i <= i_ID[10:3];
                            {wb_cyc, wb_stb, wb_we} <= 3'b111;
                            wait_for_ack <= 1;
                        end else begin
                            if(wb_ack && wait_for_ack)
                            begin
                                wait_for_ack <= 0;
                                {wb_cyc, wb_stb, wb_we} <= 0;
                                if(wb_adr == 29) begin //end TX into buffer
                                    is_TX_message_in_buffer <= 1;
                                    nominal_mode_state <= COMMAND; //END
                                end
                            end else if(~wait_for_ack) begin
                                wait_for_ack <= 1;
                                {wb_cyc, wb_stb, wb_we} <= 3'b111;
                                wb_adr <= wb_adr + 1;
                                case(wb_adr) //previous adr always
                                    10: wb_dat_i <= {i_ID[2:0], 1'd0, i_TX_data_len};
                                    11: wb_dat_i <= i_data_TX[63:56];
                                    12: wb_dat_i <= i_data_TX[55:48];
                                    13: wb_dat_i <= i_data_TX[47:40];
                                    14: wb_dat_i <= i_data_TX[39:32];
                                    15: wb_dat_i <= i_data_TX[31:24]; 
                                    16: wb_dat_i <= i_data_TX[23:16];
                                    17: wb_dat_i <= i_data_TX[15:8];
                                    18: wb_dat_i <= i_data_TX[7:0];
                                endcase
                            end                        
                        end  
                    end else begin
                        // if there is no new data or TX buffer available
                         nominal_mode_state <= COMMAND;
                         prev_nominal_mode_state <= TX_WRITE;
                    end                                    
				end
				
				// send commands to start transmit, update RX buff
				COMMAND:
				begin
                    prev_nominal_mode_state <= COMMAND;
                    if(wait_for_ack == 0 && wb_ack == 0) begin
                        wb_adr <= 1;
                        wb_dat_i <= {5'd0, is_RX_message_available, 1'd0, is_TX_message_in_buffer};
                        {wb_cyc, wb_stb, wb_we} <= 3'b111;
                        wait_for_ack <= 1;
                    end else if(wb_ack == 1) begin
                        is_TX_message_in_buffer <= 0;
                        wait_for_ack <= 0;
                        {wb_cyc, wb_stb, wb_we} <= 0;
                        nominal_mode_state <= RESET_DISABLE;
                    end  
                end


            
                endcase    
            end
        endcase
    end
end

can_top can_top_inst(
    //WISHBONE
    .wb_clk_i(i_clk),
    .wb_rst_i(wb_rst),
    .wb_dat_i(wb_dat_i), //8b
    .wb_dat_o(wb_dat_o), //8b
    .wb_cyc_i(wb_cyc),
    .wb_stb_i(wb_stb),
    .wb_we_i(wb_we), 
    .wb_adr_i(wb_adr), //8b
    .wb_ack_o(wb_ack),
    //GENERAL
    .clk_i(i_clk), //clock that defines physical CAN bitrate (we set clk divider and input 100MHz, so we will get 50MHz)
    .rx_i(i_CAN_RX),
    .tx_o(o_CAN_TX),
    .bus_off_on(),
    .irq_on(),
    .clkout_o()
);



assign o_module_ready = (CAN_STATE == NOMINAL_STATE) && CAN_ERROR == 0 && is_TX_buffer_available == 1;



endmodule
