`timescale 1ns / 1ps

module complex_systolic_array_4x4_conventional_fixed #(
    parameter DATA_WIDTH = 16,
    parameter FRAC_WIDTH = 12,
    parameter ACC_WIDTH  = 40
)(
    input wire clk,
    input wire reset,
    input wire [3:0] a_valid_in,
    input wire [3:0] b_valid_in,

    // ============================================================
    // A matrix input streams
    // ============================================================

    input wire signed [DATA_WIDTH-1:0] a0_real_in,
    input wire signed [DATA_WIDTH-1:0] a0_imag_in,

    input wire signed [DATA_WIDTH-1:0] a1_real_in,
    input wire signed [DATA_WIDTH-1:0] a1_imag_in,

    input wire signed [DATA_WIDTH-1:0] a2_real_in,
    input wire signed [DATA_WIDTH-1:0] a2_imag_in,

    input wire signed [DATA_WIDTH-1:0] a3_real_in,
    input wire signed [DATA_WIDTH-1:0] a3_imag_in,

    // ============================================================
    // B matrix input streams
    // ============================================================

    input wire signed [DATA_WIDTH-1:0] b0_real_in,
    input wire signed [DATA_WIDTH-1:0] b0_imag_in,

    input wire signed [DATA_WIDTH-1:0] b1_real_in,
    input wire signed [DATA_WIDTH-1:0] b1_imag_in,

    input wire signed [DATA_WIDTH-1:0] b2_real_in,
    input wire signed [DATA_WIDTH-1:0] b2_imag_in,

    input wire signed [DATA_WIDTH-1:0] b3_real_in,
    input wire signed [DATA_WIDTH-1:0] b3_imag_in,

    // ============================================================
    // C matrix outputs
    // ============================================================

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

    // ============================================================
    // A propagation wires
    // ============================================================

    wire signed [DATA_WIDTH-1:0] a00_real;
    wire signed [DATA_WIDTH-1:0] a00_imag;

    wire signed [DATA_WIDTH-1:0] a01_real;
    wire signed [DATA_WIDTH-1:0] a01_imag;

    wire signed [DATA_WIDTH-1:0] a02_real;
    wire signed [DATA_WIDTH-1:0] a02_imag;

    wire signed [DATA_WIDTH-1:0] a10_real;
    wire signed [DATA_WIDTH-1:0] a10_imag;

    wire signed [DATA_WIDTH-1:0] a11_real;
    wire signed [DATA_WIDTH-1:0] a11_imag;

    wire signed [DATA_WIDTH-1:0] a12_real;
    wire signed [DATA_WIDTH-1:0] a12_imag;

    wire signed [DATA_WIDTH-1:0] a20_real;
    wire signed [DATA_WIDTH-1:0] a20_imag;

    wire signed [DATA_WIDTH-1:0] a21_real;
    wire signed [DATA_WIDTH-1:0] a21_imag;

    wire signed [DATA_WIDTH-1:0] a22_real;
    wire signed [DATA_WIDTH-1:0] a22_imag;

    wire signed [DATA_WIDTH-1:0] a30_real;
    wire signed [DATA_WIDTH-1:0] a30_imag;

    wire signed [DATA_WIDTH-1:0] a31_real;
    wire signed [DATA_WIDTH-1:0] a31_imag;

    wire signed [DATA_WIDTH-1:0] a32_real;
    wire signed [DATA_WIDTH-1:0] a32_imag;


    // ============================================================
    // B propagation wires
    // ============================================================

    wire signed [DATA_WIDTH-1:0] b00_real;
    wire signed [DATA_WIDTH-1:0] b00_imag;

    wire signed [DATA_WIDTH-1:0] b10_real;
    wire signed [DATA_WIDTH-1:0] b10_imag;

    wire signed [DATA_WIDTH-1:0] b20_real;
    wire signed [DATA_WIDTH-1:0] b20_imag;

    wire signed [DATA_WIDTH-1:0] b01_real;
    wire signed [DATA_WIDTH-1:0] b01_imag;

    wire signed [DATA_WIDTH-1:0] b11_real;
    wire signed [DATA_WIDTH-1:0] b11_imag;

    wire signed [DATA_WIDTH-1:0] b21_real;
    wire signed [DATA_WIDTH-1:0] b21_imag;

    wire signed [DATA_WIDTH-1:0] b02_real;
    wire signed [DATA_WIDTH-1:0] b02_imag;

    wire signed [DATA_WIDTH-1:0] b12_real;
    wire signed [DATA_WIDTH-1:0] b12_imag;

    wire signed [DATA_WIDTH-1:0] b22_real;
    wire signed [DATA_WIDTH-1:0] b22_imag;

    wire signed [DATA_WIDTH-1:0] b03_real;
    wire signed [DATA_WIDTH-1:0] b03_imag;

    wire signed [DATA_WIDTH-1:0] b13_real;
    wire signed [DATA_WIDTH-1:0] b13_imag;

    wire signed [DATA_WIDTH-1:0] b23_real;
    wire signed [DATA_WIDTH-1:0] b23_imag;


    // ============================================================
    // Validity follows the same one-cycle systolic hops as each operand.
    wire a00_valid;
    wire a01_valid;
    wire a02_valid;
    wire a10_valid;
    wire a11_valid;
    wire a12_valid;
    wire a20_valid;
    wire a21_valid;
    wire a22_valid;
    wire a30_valid;
    wire a31_valid;
    wire a32_valid;
    wire b00_valid;
    wire b01_valid;
    wire b02_valid;
    wire b03_valid;
    wire b10_valid;
    wire b11_valid;
    wire b12_valid;
    wire b13_valid;
    wire b20_valid;
    wire b21_valid;
    wire b22_valid;
    wire b23_valid;

    // ROW 0
    // ============================================================

    // PE00
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE00 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a_valid_in[0]), .a_valid_out(a00_valid),
        .b_valid_in(b_valid_in[0]), .b_valid_out(b00_valid),

        .a_real_in(a0_real_in),
        .a_imag_in(a0_imag_in),

        .b_real_in(b0_real_in),
        .b_imag_in(b0_imag_in),

        .a_real_out(a00_real),
        .a_imag_out(a00_imag),

        .b_real_out(b00_real),
        .b_imag_out(b00_imag),

        .acc_real_out(c00_real),
        .acc_imag_out(c00_imag)
    );


    // PE01
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE01 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a00_valid), .a_valid_out(a01_valid),
        .b_valid_in(b_valid_in[1]), .b_valid_out(b01_valid),

        .a_real_in(a00_real),
        .a_imag_in(a00_imag),

        .b_real_in(b1_real_in),
        .b_imag_in(b1_imag_in),

        .a_real_out(a01_real),
        .a_imag_out(a01_imag),

        .b_real_out(b01_real),
        .b_imag_out(b01_imag),

        .acc_real_out(c01_real),
        .acc_imag_out(c01_imag)
    );


    // PE02
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE02 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a01_valid), .a_valid_out(a02_valid),
        .b_valid_in(b_valid_in[2]), .b_valid_out(b02_valid),

        .a_real_in(a01_real),
        .a_imag_in(a01_imag),

        .b_real_in(b2_real_in),
        .b_imag_in(b2_imag_in),

        .a_real_out(a02_real),
        .a_imag_out(a02_imag),

        .b_real_out(b02_real),
        .b_imag_out(b02_imag),

        .acc_real_out(c02_real),
        .acc_imag_out(c02_imag)
    );


    // PE03
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE03 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a02_valid), .a_valid_out(),
        .b_valid_in(b_valid_in[3]), .b_valid_out(b03_valid),

        .a_real_in(a02_real),
        .a_imag_in(a02_imag),

        .b_real_in(b3_real_in),
        .b_imag_in(b3_imag_in),

        .a_real_out(),
        .a_imag_out(),

        .b_real_out(b03_real),
        .b_imag_out(b03_imag),

        .acc_real_out(c03_real),
        .acc_imag_out(c03_imag)
    );


    // ============================================================
    // ROW 1
    // ============================================================

    // PE10
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE10 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a_valid_in[1]), .a_valid_out(a10_valid),
        .b_valid_in(b00_valid), .b_valid_out(b10_valid),

        .a_real_in(a1_real_in),
        .a_imag_in(a1_imag_in),

        .b_real_in(b00_real),
        .b_imag_in(b00_imag),

        .a_real_out(a10_real),
        .a_imag_out(a10_imag),

        .b_real_out(b10_real),
        .b_imag_out(b10_imag),

        .acc_real_out(c10_real),
        .acc_imag_out(c10_imag)
    );


    // PE11
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE11 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a10_valid), .a_valid_out(a11_valid),
        .b_valid_in(b01_valid), .b_valid_out(b11_valid),

        .a_real_in(a10_real),
        .a_imag_in(a10_imag),

        .b_real_in(b01_real),
        .b_imag_in(b01_imag),

        .a_real_out(a11_real),
        .a_imag_out(a11_imag),

        .b_real_out(b11_real),
        .b_imag_out(b11_imag),

        .acc_real_out(c11_real),
        .acc_imag_out(c11_imag)
    );


    // PE12
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE12 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a11_valid), .a_valid_out(a12_valid),
        .b_valid_in(b02_valid), .b_valid_out(b12_valid),

        .a_real_in(a11_real),
        .a_imag_in(a11_imag),

        .b_real_in(b02_real),
        .b_imag_in(b02_imag),

        .a_real_out(a12_real),
        .a_imag_out(a12_imag),

        .b_real_out(b12_real),
        .b_imag_out(b12_imag),

        .acc_real_out(c12_real),
        .acc_imag_out(c12_imag)
    );


    // PE13
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE13 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a12_valid), .a_valid_out(),
        .b_valid_in(b03_valid), .b_valid_out(b13_valid),

        .a_real_in(a12_real),
        .a_imag_in(a12_imag),

        .b_real_in(b03_real),
        .b_imag_in(b03_imag),

        .a_real_out(),
        .a_imag_out(),

        .b_real_out(b13_real),
        .b_imag_out(b13_imag),

        .acc_real_out(c13_real),
        .acc_imag_out(c13_imag)
    );


    // ============================================================
    // ROW 2
    // ============================================================

    // PE20
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE20 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a_valid_in[2]), .a_valid_out(a20_valid),
        .b_valid_in(b10_valid), .b_valid_out(b20_valid),

        .a_real_in(a2_real_in),
        .a_imag_in(a2_imag_in),

        .b_real_in(b10_real),
        .b_imag_in(b10_imag),

        .a_real_out(a20_real),
        .a_imag_out(a20_imag),

        .b_real_out(b20_real),
        .b_imag_out(b20_imag),

        .acc_real_out(c20_real),
        .acc_imag_out(c20_imag)
    );


    // PE21
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE21 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a20_valid), .a_valid_out(a21_valid),
        .b_valid_in(b11_valid), .b_valid_out(b21_valid),

        .a_real_in(a20_real),
        .a_imag_in(a20_imag),

        .b_real_in(b11_real),
        .b_imag_in(b11_imag),

        .a_real_out(a21_real),
        .a_imag_out(a21_imag),

        .b_real_out(b21_real),
        .b_imag_out(b21_imag),

        .acc_real_out(c21_real),
        .acc_imag_out(c21_imag)
    );


    // PE22
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE22 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a21_valid), .a_valid_out(a22_valid),
        .b_valid_in(b12_valid), .b_valid_out(b22_valid),

        .a_real_in(a21_real),
        .a_imag_in(a21_imag),

        .b_real_in(b12_real),
        .b_imag_in(b12_imag),

        .a_real_out(a22_real),
        .a_imag_out(a22_imag),

        .b_real_out(b22_real),
        .b_imag_out(b22_imag),

        .acc_real_out(c22_real),
        .acc_imag_out(c22_imag)
    );


    // PE23
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE23 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a22_valid), .a_valid_out(),
        .b_valid_in(b13_valid), .b_valid_out(b23_valid),

        .a_real_in(a22_real),
        .a_imag_in(a22_imag),

        .b_real_in(b13_real),
        .b_imag_in(b13_imag),

        .a_real_out(),
        .a_imag_out(),

        .b_real_out(b23_real),
        .b_imag_out(b23_imag),

        .acc_real_out(c23_real),
        .acc_imag_out(c23_imag)
    );


    // ============================================================
    // ROW 3
    // ============================================================

    // PE30
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE30 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a_valid_in[3]), .a_valid_out(a30_valid),
        .b_valid_in(b20_valid), .b_valid_out(),

        .a_real_in(a3_real_in),
        .a_imag_in(a3_imag_in),

        .b_real_in(b20_real),
        .b_imag_in(b20_imag),

        .a_real_out(a30_real),
        .a_imag_out(a30_imag),

        .b_real_out(),
        .b_imag_out(),

        .acc_real_out(c30_real),
        .acc_imag_out(c30_imag)
    );


    // PE31
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE31 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a30_valid), .a_valid_out(a31_valid),
        .b_valid_in(b21_valid), .b_valid_out(),

        .a_real_in(a30_real),
        .a_imag_in(a30_imag),

        .b_real_in(b21_real),
        .b_imag_in(b21_imag),

        .a_real_out(a31_real),
        .a_imag_out(a31_imag),

        .b_real_out(),
        .b_imag_out(),

        .acc_real_out(c31_real),
        .acc_imag_out(c31_imag)
    );


    // PE32
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE32 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a31_valid), .a_valid_out(a32_valid),
        .b_valid_in(b22_valid), .b_valid_out(),

        .a_real_in(a31_real),
        .a_imag_in(a31_imag),

        .b_real_in(b22_real),
        .b_imag_in(b22_imag),

        .a_real_out(a32_real),
        .a_imag_out(a32_imag),

        .b_real_out(),
        .b_imag_out(),

        .acc_real_out(c32_real),
        .acc_imag_out(c32_imag)
    );


    // PE33
    complex_processing_element_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) PE33 (
        .clk(clk),
        .reset(reset),
        .a_valid_in(a32_valid), .a_valid_out(),
        .b_valid_in(b23_valid), .b_valid_out(),

        .a_real_in(a32_real),
        .a_imag_in(a32_imag),

        .b_real_in(b23_real),
        .b_imag_in(b23_imag),

        .a_real_out(),
        .a_imag_out(),

        .b_real_out(),
        .b_imag_out(),

        .acc_real_out(c33_real),
        .acc_imag_out(c33_imag)
    );

endmodule