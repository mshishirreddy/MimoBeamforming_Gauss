`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 17:05:29
// Design Name: 
// Module Name: systolic_array_2x2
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

module systolic_array_2x2 #(
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32
)(
    input wire clk,
    input wire reset,

    // A matrix enters from the left
    input wire signed [DATA_WIDTH-1:0] a0_in,
    input wire signed [DATA_WIDTH-1:0] a1_in,

    // B matrix enters from the top
    input wire signed [DATA_WIDTH-1:0] b0_in,
    input wire signed [DATA_WIDTH-1:0] b1_in,

    // Result matrix
    output wire signed [ACC_WIDTH-1:0] c00,
    output wire signed [ACC_WIDTH-1:0] c01,
    output wire signed [ACC_WIDTH-1:0] c10,
    output wire signed [ACC_WIDTH-1:0] c11
);

    // Connections between PEs
    wire signed [DATA_WIDTH-1:0] a00_to_a01;
    wire signed [DATA_WIDTH-1:0] a10_to_a11;

    wire signed [DATA_WIDTH-1:0] b00_to_b10;
    wire signed [DATA_WIDTH-1:0] b01_to_b11;

    // PE00
    processing_element #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE00 (
        .clk(clk),
        .reset(reset),

        .a_in(a0_in),
        .b_in(b0_in),

        .a_out(a00_to_a01),
        .b_out(b00_to_b10),

        .acc_out(c00)
    );

    // PE01
    processing_element #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE01 (
        .clk(clk),
        .reset(reset),

        .a_in(a00_to_a01),
        .b_in(b1_in),

        .a_out(),
        .b_out(b01_to_b11),

        .acc_out(c01)
    );

    // PE10
    processing_element #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE10 (
        .clk(clk),
        .reset(reset),

        .a_in(a1_in),
        .b_in(b00_to_b10),

        .a_out(a10_to_a11),
        .b_out(),

        .acc_out(c10)
    );

    // PE11
    processing_element #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE11 (
        .clk(clk),
        .reset(reset),

        .a_in(a10_to_a11),
        .b_in(b01_to_b11),

        .a_out(),
        .b_out(),

        .acc_out(c11)
    );

endmodule
