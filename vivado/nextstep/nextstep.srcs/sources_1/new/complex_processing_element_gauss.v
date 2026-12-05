`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 18:19:25
// Design Name: 
// Module Name: complex_processing_element_gauss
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


`timescale 1ns / 1ps

module complex_processing_element_gauss #(
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32
)(
    input wire clk,
    input wire reset,

    // Complex A input
    input wire signed [DATA_WIDTH-1:0] a_real_in,
    input wire signed [DATA_WIDTH-1:0] a_imag_in,

    // Complex B input
    input wire signed [DATA_WIDTH-1:0] b_real_in,
    input wire signed [DATA_WIDTH-1:0] b_imag_in,

    // Complex A forwarded to the right
    output reg signed [DATA_WIDTH-1:0] a_real_out,
    output reg signed [DATA_WIDTH-1:0] a_imag_out,

    // Complex B forwarded downward
    output reg signed [DATA_WIDTH-1:0] b_real_out,
    output reg signed [DATA_WIDTH-1:0] b_imag_out,

    // Complex accumulated result
    output reg signed [ACC_WIDTH-1:0] acc_real_out,
    output reg signed [ACC_WIDTH-1:0] acc_imag_out
);

    // ---------------------------------------------------------
    // Gauss complex multiplication
    //
    // (a + jb)(c + jd)
    //
    // p1 = ac
    // p2 = bd
    // p3 = (a+b)(c+d)
    //
    // Real = p1 - p2
    // Imag = p3 - p1 - p2
    // ---------------------------------------------------------

    wire signed [DATA_WIDTH:0] a_sum;
    wire signed [DATA_WIDTH:0] b_sum;

    wire signed [(2*DATA_WIDTH)-1:0] p1;
    wire signed [(2*DATA_WIDTH)-1:0] p2;

    wire signed [(2*DATA_WIDTH)+1:0] p3;

    wire signed [(2*DATA_WIDTH)+1:0] mult_real;
    wire signed [(2*DATA_WIDTH)+1:0] mult_imag;

    assign a_sum = a_real_in + a_imag_in;
    assign b_sum = b_real_in + b_imag_in;

    assign p1 = a_real_in * b_real_in;
    assign p2 = a_imag_in * b_imag_in;
    assign p3 = a_sum * b_sum;

    assign mult_real = p1 - p2;
    assign mult_imag = p3 - p1 - p2;

    // ---------------------------------------------------------
    // Clocked PE
    // ---------------------------------------------------------

    always @(posedge clk) begin

        if (reset) begin

            a_real_out <= 0;
            a_imag_out <= 0;

            b_real_out <= 0;
            b_imag_out <= 0;

            acc_real_out <= 0;
            acc_imag_out <= 0;

        end else begin

            // Accumulate complex multiplication result
            acc_real_out <= acc_real_out + mult_real;
            acc_imag_out <= acc_imag_out + mult_imag;

            // Forward A to the right
            a_real_out <= a_real_in;
            a_imag_out <= a_imag_in;

            // Forward B downward
            b_real_out <= b_real_in;
            b_imag_out <= b_imag_in;

        end

    end

endmodule