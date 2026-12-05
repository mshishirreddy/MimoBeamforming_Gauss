`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 14:44:07
// Design Name: 
// Module Name: processing_element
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


module processing_element #(
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32
)(
    input  wire                         clk,
    input  wire                         reset,

    input  wire signed [DATA_WIDTH-1:0] a_in,
    input  wire signed [DATA_WIDTH-1:0] b_in,

    output reg  signed [DATA_WIDTH-1:0] a_out,
    output reg  signed [DATA_WIDTH-1:0] b_out,

    output reg  signed [ACC_WIDTH-1:0]  acc_out
);

    // Multiplication result
    wire signed [(2*DATA_WIDTH)-1:0] product;

    assign product = a_in * b_in;

    always @(posedge clk) begin

        if (reset) begin

            a_out   <= 0;
            b_out   <= 0;
            acc_out <= 0;

        end else begin

            // Perform multiply-accumulate
            acc_out <= acc_out + product;

            // Pass data to neighboring PE
            a_out <= a_in;
            b_out <= b_in;

        end

    end

endmodule
