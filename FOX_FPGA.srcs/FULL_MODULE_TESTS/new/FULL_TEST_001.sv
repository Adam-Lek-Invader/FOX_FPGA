`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 20.11.2026 14:59:01
// Design Name: 
// Module Name: FULL_TEST_001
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


module FULL_TEST_001(
    input clk,
    output done
);
    reg uart_rxd_out;
    
    reg [2:0] sw = 0;
    reg reset = 0;

    // Manual XADC interface
    reg manual_EOC = 0;
    reg manual_EOS = 0;
    reg [11:0] manual_data = 0;
    reg manual_en = 1;
    
    defparam DUT.softCPU_i.DEBUG_PWM_fade_0.inst.MAIN_CLK_PRE = 1;
    defparam DUT.softCPU_i.ADC_averaging_0.inst.AVG_SAM_N = 1; //2 samples to go through
    initial
    begin
        force DUT.softCPU_i.XADC_controller_block.inst.manual_en = manual_en;
        force DUT.softCPU_i.XADC_controller_block.inst.manual_EOS = manual_EOS;
        force DUT.softCPU_i.XADC_controller_block.inst.manual_EOC = manual_EOC;
        force DUT.softCPU_i.XADC_controller_block.inst.manual_data = manual_data;
    end

    // Analog inputs
    reg vaux4_n, vaux4_p;
    reg vaux5_n, vaux5_p;
    reg vaux6_n, vaux6_p;
    reg vaux7_n, vaux7_p;
    reg vn_in, vp_in;

    // XADC synchronization
    reg xadc_syn = 1;
    reg [2:0] xadc_state = 0; //0,1,2,3,4
    reg [2:0] xadc_clk_cnt = 1;
    always @(posedge clk)
    begin
        if(xadc_syn == 1)
        begin
            xadc_clk_cnt <= xadc_clk_cnt + 1;
            if(xadc_clk_cnt == 0)
            begin
                manual_EOC <= 1;
                if(xadc_state == 4)
                begin
                    xadc_state <= 0;
                    manual_EOS <= 1;
                    xadc_syn <= 0;
                end else xadc_state <= xadc_state + 1;
            end
        end
        
        if(manual_EOC == 1) manual_EOC <= 0;
        if(manual_EOS == 1) manual_EOS <= 0;
    end







    // ==================================
    // OUTPUT SIGNALS
    // ==================================
    wire [3:0] led;
    wire led0_b;
    wire uart_txd_in;

    // ==================================
    // DUT INSTANTIATION
    // ==================================
    softCPU_wrapper DUT (
        .CLK100MHZ    (clk),
        .led          (led),
        .led0_b       (led0_b),
        
        .reset        (reset),
        .sw           (sw),
        .uart_rxd_out (uart_rxd_out),
        .uart_txd_in  (uart_txd_in),

        .vaux4_n      (vaux4_n),
        .vaux4_p      (vaux4_p),
        .vaux5_n      (vaux5_n),
        .vaux5_p      (vaux5_p),
        .vaux6_n      (vaux6_n),
        .vaux6_p      (vaux6_p),
        .vaux7_n      (vaux7_n),
        .vaux7_p      (vaux7_p),
        .vn_in        (vn_in),
        .vp_in        (vp_in)
    );
    
    
    //Sim
    real y0, t, y;    
    initial
    begin
        //quiet sun load FIFO
        #60 manual_data <= 1000;
        for(int i = 0; i < 5*2; i++) begin
            wait (xadc_syn == 0);
            #20;
            xadc_syn <= 1;
        end     
        wait (xadc_syn == 0);
        $display("XADC has quiet Sun");
        
        // fast flare
        #500;
        manual_data = 1500;
        xadc_syn = 1;
        wait (xadc_syn == 0);
        $display("fast flare");
        #500;
        
        //real flare
        y0 = $itor(manual_data);
        t = 0.0;
        for(int i = 0; i < 1000*2; i++) begin
            @(posedge clk);
            y = y0 * $exp(0.0295588022415 * t);
            t = t + 1.3e-3;
            
            manual_data = $rtoi(y);
            xadc_syn = 1;
        end
        $display("real flare");
        
        
    
    end
    
    
    
    

endmodule
