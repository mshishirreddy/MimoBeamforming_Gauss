`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 18:40:31
// Design Name: 
// Module Name: complex_systolic_array_4x4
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

module complex_systolic_array_4x4 #(
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32
)(
    input wire clk,
    input wire reset,

    // =========================================================
    // A matrix enters from the left
    // =========================================================

    input wire signed [DATA_WIDTH-1:0] a0_real_in,
    input wire signed [DATA_WIDTH-1:0] a0_imag_in,

    input wire signed [DATA_WIDTH-1:0] a1_real_in,
    input wire signed [DATA_WIDTH-1:0] a1_imag_in,

    input wire signed [DATA_WIDTH-1:0] a2_real_in,
    input wire signed [DATA_WIDTH-1:0] a2_imag_in,

    input wire signed [DATA_WIDTH-1:0] a3_real_in,
    input wire signed [DATA_WIDTH-1:0] a3_imag_in,

    // =========================================================
    // B matrix enters from the top
    // =========================================================

    input wire signed [DATA_WIDTH-1:0] b0_real_in,
    input wire signed [DATA_WIDTH-1:0] b0_imag_in,

    input wire signed [DATA_WIDTH-1:0] b1_real_in,
    input wire signed [DATA_WIDTH-1:0] b1_imag_in,

    input wire signed [DATA_WIDTH-1:0] b2_real_in,
    input wire signed [DATA_WIDTH-1:0] b2_imag_in,

    input wire signed [DATA_WIDTH-1:0] b3_real_in,
    input wire signed [DATA_WIDTH-1:0] b3_imag_in,

    // =========================================================
    // Complex result matrix
    // =========================================================

    output wire signed [ACC_WIDTH-1:0] c00_real,
    output wire signed [ACC_WIDTH-1:0] c00_imag,
    output wire signed [ACC_WIDTH-1:0] c01_real,
    output wire signed [ACC_WIDTH-1:0] c01_imag,
    output wire signed [ACC_WIDTH-1:0] c02_real,
    output wire signed [ACC_WIDTH-1:0] c02_imag,
    output wire signed [ACC_WIDTH-1:0] c03_real,
    output wire signed [ACC_WIDTH-1:0] c03_imag,

    output wire signed [ACC_WIDTH-1:0] c10_real,
    output wire signed [ACC_WIDTH-1:0] c10_imag,
    output wire signed [ACC_WIDTH-1:0] c11_real,
    output wire signed [ACC_WIDTH-1:0] c11_imag,
    output wire signed [ACC_WIDTH-1:0] c12_real,
    output wire signed [ACC_WIDTH-1:0] c12_imag,
    output wire signed [ACC_WIDTH-1:0] c13_real,
    output wire signed [ACC_WIDTH-1:0] c13_imag,

    output wire signed [ACC_WIDTH-1:0] c20_real,
    output wire signed [ACC_WIDTH-1:0] c20_imag,
    output wire signed [ACC_WIDTH-1:0] c21_real,
    output wire signed [ACC_WIDTH-1:0] c21_imag,
    output wire signed [ACC_WIDTH-1:0] c22_real,
    output wire signed [ACC_WIDTH-1:0] c22_imag,
    output wire signed [ACC_WIDTH-1:0] c23_real,
    output wire signed [ACC_WIDTH-1:0] c23_imag,

    output wire signed [ACC_WIDTH-1:0] c30_real,
    output wire signed [ACC_WIDTH-1:0] c30_imag,
    output wire signed [ACC_WIDTH-1:0] c31_real,
    output wire signed [ACC_WIDTH-1:0] c31_imag,
    output wire signed [ACC_WIDTH-1:0] c32_real,
    output wire signed [ACC_WIDTH-1:0] c32_imag,
    output wire signed [ACC_WIDTH-1:0] c33_real,
    output wire signed [ACC_WIDTH-1:0] c33_imag
);

    // =========================================================
    // A propagation wires
    // =========================================================

    wire signed [DATA_WIDTH-1:0] a00_r, a00_i;
    wire signed [DATA_WIDTH-1:0] a01_r, a01_i;
    wire signed [DATA_WIDTH-1:0] a02_r, a02_i;

    wire signed [DATA_WIDTH-1:0] a10_r, a10_i;
    wire signed [DATA_WIDTH-1:0] a11_r, a11_i;
    wire signed [DATA_WIDTH-1:0] a12_r, a12_i;

    wire signed [DATA_WIDTH-1:0] a20_r, a20_i;
    wire signed [DATA_WIDTH-1:0] a21_r, a21_i;
    wire signed [DATA_WIDTH-1:0] a22_r, a22_i;

    wire signed [DATA_WIDTH-1:0] a30_r, a30_i;
    wire signed [DATA_WIDTH-1:0] a31_r, a31_i;
    wire signed [DATA_WIDTH-1:0] a32_r, a32_i;

    // =========================================================
    // B propagation wires
    // =========================================================

    wire signed [DATA_WIDTH-1:0] b00_r, b00_i;
    wire signed [DATA_WIDTH-1:0] b10_r, b10_i;
    wire signed [DATA_WIDTH-1:0] b20_r, b20_i;

    wire signed [DATA_WIDTH-1:0] b01_r, b01_i;
    wire signed [DATA_WIDTH-1:0] b11_r, b11_i;
    wire signed [DATA_WIDTH-1:0] b21_r, b21_i;

    wire signed [DATA_WIDTH-1:0] b02_r, b02_i;
    wire signed [DATA_WIDTH-1:0] b12_r, b12_i;
    wire signed [DATA_WIDTH-1:0] b22_r, b22_i;

    wire signed [DATA_WIDTH-1:0] b03_r, b03_i;
    wire signed [DATA_WIDTH-1:0] b13_r, b13_i;
    wire signed [DATA_WIDTH-1:0] b23_r, b23_i;


    // =========================================================
    // ROW 0
    // =========================================================

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE00 (
        clk, reset,
        a0_real_in, a0_imag_in,
        b0_real_in, b0_imag_in,
        a00_r, a00_i,
        b00_r, b00_i,
        c00_real, c00_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE01 (
        clk, reset,
        a00_r, a00_i,
        b1_real_in, b1_imag_in,
        a01_r, a01_i,
        b01_r, b01_i,
        c01_real, c01_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE02 (
        clk, reset,
        a01_r, a01_i,
        b2_real_in, b2_imag_in,
        a02_r, a02_i,
        b02_r, b02_i,
        c02_real, c02_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE03 (
        clk, reset,
        a02_r, a02_i,
        b3_real_in, b3_imag_in,
        ,
        ,
        b03_r, b03_i,
        c03_real, c03_imag
    );


    // =========================================================
    // ROW 1
    // =========================================================

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE10 (
        clk, reset,
        a1_real_in, a1_imag_in,
        b00_r, b00_i,
        a10_r, a10_i,
        b10_r, b10_i,
        c10_real, c10_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE11 (
        clk, reset,
        a10_r, a10_i,
        b01_r, b01_i,
        a11_r, a11_i,
        b11_r, b11_i,
        c11_real, c11_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE12 (
        clk, reset,
        a11_r, a11_i,
        b02_r, b02_i,
        a12_r, a12_i,
        b12_r, b12_i,
        c12_real, c12_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE13 (
        clk, reset,
        a12_r, a12_i,
        b03_r, b03_i,
        ,
        ,
        b13_r, b13_i,
        c13_real, c13_imag
    );


    // =========================================================
    // ROW 2
    // =========================================================

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE20 (
        clk, reset,
        a2_real_in, a2_imag_in,
        b10_r, b10_i,
        a20_r, a20_i,
        b20_r, b20_i,
        c20_real, c20_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE21 (
        clk, reset,
        a20_r, a20_i,
        b11_r, b11_i,
        a21_r, a21_i,
        b21_r, b21_i,
        c21_real, c21_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE22 (
        clk, reset,
        a21_r, a21_i,
        b12_r, b12_i,
        a22_r, a22_i,
        b22_r, b22_i,
        c22_real, c22_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE23 (
        clk, reset,
        a22_r, a22_i,
        b13_r, b13_i,
        ,
        ,
        b23_r, b23_i,
        c23_real, c23_imag
    );


    // =========================================================
    // ROW 3
    // =========================================================

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE30 (
        clk, reset,
        a3_real_in, a3_imag_in,
        b20_r, b20_i,
        a30_r, a30_i,
        ,
        ,
        c30_real, c30_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE31 (
        clk, reset,
        a30_r, a30_i,
        b21_r, b21_i,
        a31_r, a31_i,
        ,
        ,
        c31_real, c31_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE32 (
        clk, reset,
        a31_r, a31_i,
        b22_r, b22_i,
        a32_r, a32_i,
        ,
        ,
        c32_real, c32_imag
    );

    complex_processing_element_gauss #(DATA_WIDTH, ACC_WIDTH) PE33 (
        clk, reset,
        a32_r, a32_i,
        b23_r, b23_i,
        ,
        ,
        ,
        ,
        c33_real, c33_imag
    );

endmodule
