`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 17:39:48
// Design Name: 
// Module Name: systolic_array_4x4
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

module systolic_array_4x4 #(
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32
)(
    input wire clk,
    input wire reset,

    // A matrix enters from the left
    input wire signed [DATA_WIDTH-1:0] a0_in,
    input wire signed [DATA_WIDTH-1:0] a1_in,
    input wire signed [DATA_WIDTH-1:0] a2_in,
    input wire signed [DATA_WIDTH-1:0] a3_in,

    // B matrix enters from the top
    input wire signed [DATA_WIDTH-1:0] b0_in,
    input wire signed [DATA_WIDTH-1:0] b1_in,
    input wire signed [DATA_WIDTH-1:0] b2_in,
    input wire signed [DATA_WIDTH-1:0] b3_in,

    // Result matrix
    output wire signed [ACC_WIDTH-1:0] c00,
    output wire signed [ACC_WIDTH-1:0] c01,
    output wire signed [ACC_WIDTH-1:0] c02,
    output wire signed [ACC_WIDTH-1:0] c03,

    output wire signed [ACC_WIDTH-1:0] c10,
    output wire signed [ACC_WIDTH-1:0] c11,
    output wire signed [ACC_WIDTH-1:0] c12,
    output wire signed [ACC_WIDTH-1:0] c13,

    output wire signed [ACC_WIDTH-1:0] c20,
    output wire signed [ACC_WIDTH-1:0] c21,
    output wire signed [ACC_WIDTH-1:0] c22,
    output wire signed [ACC_WIDTH-1:0] c23,

    output wire signed [ACC_WIDTH-1:0] c30,
    output wire signed [ACC_WIDTH-1:0] c31,
    output wire signed [ACC_WIDTH-1:0] c32,
    output wire signed [ACC_WIDTH-1:0] c33
);

    // A propagation wires
    wire signed [DATA_WIDTH-1:0] a00, a01, a02;
    wire signed [DATA_WIDTH-1:0] a10, a11, a12;
    wire signed [DATA_WIDTH-1:0] a20, a21, a22;
    wire signed [DATA_WIDTH-1:0] a30, a31, a32;

    // B propagation wires
    wire signed [DATA_WIDTH-1:0] b00, b10, b20;
    wire signed [DATA_WIDTH-1:0] b01, b11, b21;
    wire signed [DATA_WIDTH-1:0] b02, b12, b22;
    wire signed [DATA_WIDTH-1:0] b03, b13, b23;

    // =========================================================
    // Row 0
    // =========================================================

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE00 (
        clk, reset, a0_in, b0_in, a00, b00, c00
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE01 (
        clk, reset, a00, b1_in, a01, b01, c01
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE02 (
        clk, reset, a01, b2_in, a02, b02, c02
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE03 (
        clk, reset, a02, b3_in, , b03, c03
    );

    // =========================================================
    // Row 1
    // =========================================================

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE10 (
        clk, reset, a1_in, b00, a10, b10, c10
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE11 (
        clk, reset, a10, b01, a11, b11, c11
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE12 (
        clk, reset, a11, b02, a12, b12, c12
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE13 (
        clk, reset, a12, b03, , b13, c13
    );

    // =========================================================
    // Row 2
    // =========================================================

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE20 (
        clk, reset, a2_in, b10, a20, b20, c20
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE21 (
        clk, reset, a20, b11, a21, b21, c21
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE22 (
        clk, reset, a21, b12, a22, b22, c22
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE23 (
        clk, reset, a22, b13, , b23, c23
    );

    // =========================================================
    // Row 3
    // =========================================================

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE30 (
        clk, reset, a3_in, b20, a30, , c30
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE31 (
        clk, reset, a30, b21, a31, , c31
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE32 (
        clk, reset, a31, b22, a32, , c32
    );

    processing_element #(DATA_WIDTH, ACC_WIDTH) PE33 (
        clk, reset, a32, b23, , , c33
    );

endmodule
