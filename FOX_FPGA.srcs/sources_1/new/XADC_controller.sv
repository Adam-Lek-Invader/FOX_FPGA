`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.11.2026 18:41:47
// Design Name: 
// Module Name: XADC_controller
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

parameter CLK_CNT_N = 32;

module XADC_controller(
    input wire clk,
    output [11:0] temp,
    output [11:0] adc4,
    output [11:0] adc5,
    output [11:0] adc6,
    output [11:0] adc7,
    output reg data_ready = 0, //one clk sig after rewritting of data
    output reg t_valid = 0, //not up, when during rewriting data
    output reg [CLK_CNT_N-1:0] clk_ticks_per_seq = 0,
    
    input wire vp_in,
    input wire vn_in,
    input wire vaux4_p,
    input wire vaux4_n,
    input wire vaux5_p,
    input wire vaux5_n,
    input wire vaux6_p,
    input wire vaux6_n,
    input wire vaux7_p,
    input wire vaux7_n
);
    // FOR SIMULATION OVERDRIVE
    wire manual_en = 0;
    wire manual_EOS = 0;
    wire manual_EOC = 0;
    wire [11:0] manual_data;
    
        
    typedef enum logic [2:0] {R_TEMP=0, R_ADC4=1, R_ADC5=2, R_ADC6=3, R_ADC7=4} cur_read_t;
    
    // Wait for conversion of channel, after conversion ...
    typedef enum logic [1:0] {S_WAIT_CONV, S_DRP_ENABLE, S_WAIT_READ} state_t;
    
    // registers for the output data of the controller
    reg [11:0] adc_read_regs [4:0] = '{default: 12'd0};
    assign temp = adc_read_regs[0];
    assign adc4 = adc_read_regs[1];
    assign adc5 = adc_read_regs[2];
    assign adc6 = adc_read_regs[3];
    assign adc7 = adc_read_regs[4];
    
    //synchronization signals
    wire EOS = (manual_en ? manual_EOS : xadc_EOS);   //End Of Sequence from XADC
    wire EOC = (manual_en ? manual_EOC : xadc_EOC);   //End of Conversion
    cur_read_t cur_read = R_TEMP;
    state_t state = S_WAIT_CONV;
    wire wire_busy_adc;
    
    // middle wires    
    wire [15:0] drp_out_data;
    wire [4:0] wire_channel;
    
    // regs
    reg drp_den_in = 0;
    reg drp_we_in = 0;
    reg [6:0] drp_address = 0;
    reg EOS_syn = 0;
    reg [CLK_CNT_N-1:0] clk_cnt_per_seq = 0; //clk counter of how many clk ticks happen per EOS
    
    always@(posedge clk) begin   
        case (state)
            S_WAIT_CONV:    //waits for conversion of a channel
            begin
                t_valid <= 1;
                data_ready <= 0;
                if(EOC == 1) state <= S_DRP_ENABLE;
                if(EOS == 1) EOS_syn <= 1;
            end
        
            S_DRP_ENABLE:   //starts DRP read from static regs
            begin
                t_valid <= 0;
                state <= S_WAIT_READ;
                drp_den_in <= 1;
            end
            
             S_WAIT_READ:   //waits for DRP to return data (ADC readings)
             begin
                drp_den_in <= 0;           
                
                if(drp_ready == 1) begin    //signal that data out is ready to be read
                    adc_read_regs[cur_read] <= (manual_en ? manual_data : drp_out_data[15:4]);
                    state <= S_WAIT_CONV;  
                    if(EOS_syn == 1) begin  //for safty to synchronise with EOS
                        EOS_syn <= 0;
                        cur_read <= R_TEMP;
                        data_ready <= 1;    //1 clk pulse of that entire sequence is ready
                    end else begin
                        case(cur_read)  //changing states to next one
                            R_TEMP:  cur_read <= R_ADC4;  // on-chip temperature
                            R_ADC4:  cur_read <= R_ADC5;    // VAUX4
                            R_ADC5:  cur_read <= R_ADC6;    // VAUX5
                            R_ADC6:  cur_read <= R_ADC7;    // VAUX6
                        endcase
                    end
                end
            end
            
            
        
        
        endcase 
        // change drp address
        case (cur_read)
            R_TEMP:  drp_address <= 7'h00;  // on-chip temperature
            R_ADC4:  drp_address <= 7'h14;  // VAUX4
            R_ADC5:  drp_address <= 7'h15;  // VAUX5
            R_ADC6:  drp_address <= 7'h16;  // VAUX6
            R_ADC7:  drp_address <= 7'h17;  // VAUX7
            default: drp_address <= 7'h00;
        endcase
        
        // clk conuter per EOS
        if(EOS == 1)
        begin
            clk_ticks_per_seq <= clk_cnt_per_seq;
            clk_cnt_per_seq <= 0;
        end else begin
            if(&clk_cnt_per_seq == 0) //overflow check with "reduction AND", stops clk cnt if it is full
            clk_cnt_per_seq <= clk_cnt_per_seq + 1;           
        end
    end
    
    
    ila_0 ila_xadc0(
        .clk(clk),
        .probe0(xadc_EOS),
        .probe1(xadc_EOC),
        .probe2(clk_cnt_per_seq),
        .probe3(adc_read_regs[1]),
        .probe4(drp_out_data)
    );
    
    
    xadc_0 xadc(
        .daddr_in(drp_address),       // [6:0] Address bus for the dynamic reconfiguration port
        .dclk_in(clk),         // Clock input for the dynamic reconfiguration port
        .den_in(drp_den_in),             // Enable Signal for the dynamic reconfiguration port
        .di_in(0),               // [15:0] Input data bus for the dynamic reconfiguration port
        .dwe_in(drp_we_in),              // Write Enable for the dynamic reconfiguration port
        .reset_in(0),            // Reset signal for the System Monitor control logic
        .busy_out(wire_busy_adc),            // ADC Busy signal
        .channel_out(wire_channel),         // [4:0] Channel Selection Outputs
        .do_out(drp_out_data),              // [15:0] Output data bus for dynamic reconfiguration port
        .eoc_out(xadc_EOC),       // End of Conversion Signal
        .eos_out(xadc_EOS),             // End of Sequence Signal
        .alarm_out(),          // OR'ed output of all the Alarms  
        .drdy_out(drp_ready),      // Data ready signal for the dynamic reconfiguration port
        
        .vp_in(vp_in),               // Dedicated Analog Input Pair
        .vn_in(vn_in),
        .vauxp4(vaux4_p),              // vaux4 Auxiliary channel 4
        .vauxn4(vaux4_n),
        .vauxp5(vaux5_p),              // Auxiliary channel 5
        .vauxn5(vaux5_n),
        .vauxp6(vaux6_p),              // Auxiliary channel 5
        .vauxn6(vaux6_n),
        .vauxp7(vaux7_p),              // Auxiliary channel 6
        .vauxn7(vaux7_n)
    );
    
endmodule
