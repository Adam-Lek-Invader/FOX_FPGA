`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 14.11.2026 20:48:24
// Design Name: 
// Module Name: FIFO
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



module FIFO_delay
#(
    parameter DATA_BIT_WIDTH = 8,
    parameter FIFO_LEN = 3 //delay in clk cycles of data
)
(
    input wire clk,
    input wire en,
    input wire [DATA_BIT_WIDTH-1:0] in_data,
    output wire [DATA_BIT_WIDTH-1:0] out_data
);

// 0(new data) -> N(data to pop)
reg [DATA_BIT_WIDTH-1:0] FIFO_buffer [FIFO_LEN-1:0] = '{default: 0};

generate
    if(FIFO_LEN == 0)
    begin
        assign out_data = (en ? in_data : 0);
    end else begin
        genvar iter;
        //end
        assign out_data = FIFO_buffer[FIFO_LEN-1];
        //begin
        always @(posedge clk)
        begin
            if(en == 1)
            begin
                FIFO_buffer[0] <= in_data;
            end                
        end
        
        // all elements between
        for(iter=1; iter<FIFO_LEN; iter++)
        begin
            
            always @(posedge clk)
            begin
                if(en == 1)
                begin
                    FIFO_buffer[iter] <= FIFO_buffer[iter-1];
                end                
            end

            
        end
    end    
endgenerate    

endmodule
