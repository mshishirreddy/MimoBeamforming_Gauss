`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 19:15:50
// Design Name: 
// Module Name: complex_systolic_array_4x4_fixed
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

module complex_systolic_array_4x4_fixed #(
    parameter DATA_WIDTH = 16,
    parameter FRAC_WIDTH = 12,
    parameter ACC_WIDTH  = 40
)(
    input wire clk,
    input wire reset,

    // ====================================================
    // A matrix inputs
    // ====================================================

    input wire signed [DATA_WIDTH-1:0] a0_real_in,
    input wire signed [DATA_WIDTH-1:0] a0_imag_in,

    input wire signed [DATA_WIDTH-1:0] a1_real_in,
    input wire signed [DATA_WIDTH-1:0] a1_imag_in,

    input wire signed [DATA_WIDTH-1:0] a2_real_in,
    input wire signed [DATA_WIDTH-1:0] a2_imag_in,

    input wire signed [DATA_WIDTH-1:0] a3_real_in,
    input wire signed [DATA_WIDTH-1:0] a3_imag_in,

    // ====================================================
    // B matrix inputs
    // ====================================================

    input wire signed [DATA_WIDTH-1:0] b0_real_in,
    input wire signed [DATA_WIDTH-1:0] b0_imag_in,

    input wire signed [DATA_WIDTH-1:0] b1_real_in,
    input wire signed [DATA_WIDTH-1:0] b1_imag_in,

    input wire signed [DATA_WIDTH-1:0] b2_real_in,
    input wire signed [DATA_WIDTH-1:0] b2_imag_in,

    input wire signed [DATA_WIDTH-1:0] b3_real_in,
    input wire signed [DATA_WIDTH-1:0] b3_imag_in,

    // ====================================================
    // C = A x B outputs
    // ====================================================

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

    // ====================================================
    // A propagation wires
    // ====================================================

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


    // ====================================================
    // B propagation wires
    // ====================================================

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


    // ====================================================
    // ROW 0
    // ====================================================

    // PE00
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE00 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a0_real_in),
        .a_imag_in(a0_imag_in),

        .b_real_in(b0_real_in),
        .b_imag_in(b0_imag_in),

        .a_real_out(a00_r),
        .a_imag_out(a00_i),

        .b_real_out(b00_r),
        .b_imag_out(b00_i),

        .acc_real_out(c00_real),
        .acc_imag_out(c00_imag)
    );


    // PE01
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE01 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a00_r),
        .a_imag_in(a00_i),

        .b_real_in(b1_real_in),
        .b_imag_in(b1_imag_in),

        .a_real_out(a01_r),
        .a_imag_out(a01_i),

        .b_real_out(b01_r),
        .b_imag_out(b01_i),

        .acc_real_out(c01_real),
        .acc_imag_out(c01_imag)
    );


    // PE02
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE02 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a01_r),
        .a_imag_in(a01_i),

        .b_real_in(b2_real_in),
        .b_imag_in(b2_imag_in),

        .a_real_out(a02_r),
        .a_imag_out(a02_i),

        .b_real_out(b02_r),
        .b_imag_out(b02_i),

        .acc_real_out(c02_real),
        .acc_imag_out(c02_imag)
    );


    // PE03
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE03 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a02_r),
        .a_imag_in(a02_i),

        .b_real_in(b3_real_in),
        .b_imag_in(b3_imag_in),

        .a_real_out(),
        .a_imag_out(),

        .b_real_out(b03_r),
        .b_imag_out(b03_i),

        .acc_real_out(c03_real),
        .acc_imag_out(c03_imag)
    );


    // ====================================================
    // ROW 1
    // ====================================================

    // PE10
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE10 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a1_real_in),
        .a_imag_in(a1_imag_in),

        .b_real_in(b00_r),
        .b_imag_in(b00_i),

        .a_real_out(a10_r),
        .a_imag_out(a10_i),

        .b_real_out(b10_r),
        .b_imag_out(b10_i),

        .acc_real_out(c10_real),
        .acc_imag_out(c10_imag)
    );


    // PE11
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE11 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a10_r),
        .a_imag_in(a10_i),

        .b_real_in(b01_r),
        .b_imag_in(b01_i),

        .a_real_out(a11_r),
        .a_imag_out(a11_i),

        .b_real_out(b11_r),
        .b_imag_out(b11_i),

        .acc_real_out(c11_real),
        .acc_imag_out(c11_imag)
    );


    // PE12
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE12 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a11_r),
        .a_imag_in(a11_i),

        .b_real_in(b02_r),
        .b_imag_in(b02_i),

        .a_real_out(a12_r),
        .a_imag_out(a12_i),

        .b_real_out(b12_r),
        .b_imag_out(b12_i),

        .acc_real_out(c12_real),
        .acc_imag_out(c12_imag)
    );


    // PE13
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE13 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a12_r),
        .a_imag_in(a12_i),

        .b_real_in(b03_r),
        .b_imag_in(b03_i),

        .a_real_out(),
        .a_imag_out(),

        .b_real_out(b13_r),
        .b_imag_out(b13_i),

        .acc_real_out(c13_real),
        .acc_imag_out(c13_imag)
    );


    // ====================================================
    // ROW 2
    // ====================================================

    // PE20
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE20 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a2_real_in),
        .a_imag_in(a2_imag_in),

        .b_real_in(b10_r),
        .b_imag_in(b10_i),

        .a_real_out(a20_r),
        .a_imag_out(a20_i),

        .b_real_out(b20_r),
        .b_imag_out(b20_i),

        .acc_real_out(c20_real),
        .acc_imag_out(c20_imag)
    );


    // PE21
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE21 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a20_r),
        .a_imag_in(a20_i),

        .b_real_in(b11_r),
        .b_imag_in(b11_i),

        .a_real_out(a21_r),
        .a_imag_out(a21_i),

        .b_real_out(b21_r),
        .b_imag_out(b21_i),

        .acc_real_out(c21_real),
        .acc_imag_out(c21_imag)
    );


    // PE22
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE22 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a21_r),
        .a_imag_in(a21_i),

        .b_real_in(b12_r),
        .b_imag_in(b12_i),

        .a_real_out(a22_r),
        .a_imag_out(a22_i),

        .b_real_out(b22_r),
        .b_imag_out(b22_i),

        .acc_real_out(c22_real),
        .acc_imag_out(c22_imag)
    );


    // PE23
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE23 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a22_r),
        .a_imag_in(a22_i),

        .b_real_in(b13_r),
        .b_imag_in(b13_i),

        .a_real_out(),
        .a_imag_out(),

        .b_real_out(b23_r),
        .b_imag_out(b23_i),

        .acc_real_out(c23_real),
        .acc_imag_out(c23_imag)
    );


    // ====================================================
    // ROW 3
    // ====================================================

    // PE30
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE30 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a3_real_in),
        .a_imag_in(a3_imag_in),

        .b_real_in(b20_r),
        .b_imag_in(b20_i),

        .a_real_out(a30_r),
        .a_imag_out(a30_i),

        .b_real_out(b30_r),
        .b_imag_out(b30_i),

        .acc_real_out(c30_real),
        .acc_imag_out(c30_imag)
    );


    // PE31
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE31 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a30_r),
        .a_imag_in(a30_i),

        .b_real_in(b21_r),
        .b_imag_in(b21_i),

        .a_real_out(a31_r),
        .a_imag_out(a31_i),

        .b_real_out(b31_r),
        .b_imag_out(b31_i),

        .acc_real_out(c31_real),
        .acc_imag_out(c31_imag)
    );


    // PE32
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE32 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a31_r),
        .a_imag_in(a31_i),

        .b_real_in(b22_r),
        .b_imag_in(b22_i),

        .a_real_out(a32_r),
        .a_imag_out(a32_i),

        .b_real_out(b32_r),
        .b_imag_out(b32_i),

        .acc_real_out(c32_real),
        .acc_imag_out(c32_imag)
    );


    // PE33
    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE33 (
        .clk(clk),
        .reset(reset),

        .a_real_in(a32_r),
        .a_imag_in(a32_i),

        .b_real_in(b23_r),
        .b_imag_in(b23_i),

        .a_real_out(),
        .a_imag_out(),

        .b_real_out(),
        .b_imag_out(),

        .acc_real_out(c33_real),
        .acc_imag_out(c33_imag)
    );

endmodule

