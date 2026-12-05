`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.10.2026 22:46:03
// Design Name: 
// Module Name: complex_systolic_benchmark_conventional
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

module complex_systolic_benchmark_conventional #(
    parameter DATA_WIDTH = 16,
    parameter FRAC_WIDTH = 12,
    parameter ACC_WIDTH  = 40
)(
    input  wire clk,
    input  wire reset,

    // Only one output is exposed.
    // All 16 PE outputs contribute to it.
    output wire signed [ACC_WIDTH-1:0] checksum
);

    // ============================================================
    // Internal input registers
    //
    // These generate changing data inside the FPGA.
    // Therefore we do not need hundreds of external I/O pins.
    // ============================================================

    reg signed [DATA_WIDTH-1:0] a0_real_reg;
    reg signed [DATA_WIDTH-1:0] a0_imag_reg;

    reg signed [DATA_WIDTH-1:0] a1_real_reg;
    reg signed [DATA_WIDTH-1:0] a1_imag_reg;

    reg signed [DATA_WIDTH-1:0] a2_real_reg;
    reg signed [DATA_WIDTH-1:0] a2_imag_reg;

    reg signed [DATA_WIDTH-1:0] a3_real_reg;
    reg signed [DATA_WIDTH-1:0] a3_imag_reg;

    reg signed [DATA_WIDTH-1:0] b0_real_reg;
    reg signed [DATA_WIDTH-1:0] b0_imag_reg;

    reg signed [DATA_WIDTH-1:0] b1_real_reg;
    reg signed [DATA_WIDTH-1:0] b1_imag_reg;

    reg signed [DATA_WIDTH-1:0] b2_real_reg;
    reg signed [DATA_WIDTH-1:0] b2_imag_reg;

    reg signed [DATA_WIDTH-1:0] b3_real_reg;
    reg signed [DATA_WIDTH-1:0] b3_imag_reg;


    // ============================================================
    // Generate continuously changing test data
    // ============================================================

    always @(posedge clk) begin

        if (reset) begin

            a0_real_reg <= 16'sd1;
            a0_imag_reg <= 16'sd2;

            a1_real_reg <= 16'sd3;
            a1_imag_reg <= 16'sd4;

            a2_real_reg <= 16'sd5;
            a2_imag_reg <= 16'sd6;

            a3_real_reg <= 16'sd7;
            a3_imag_reg <= 16'sd8;

            b0_real_reg <= 16'sd9;
            b0_imag_reg <= 16'sd10;

            b1_real_reg <= 16'sd11;
            b1_imag_reg <= 16'sd12;

            b2_real_reg <= 16'sd13;
            b2_imag_reg <= 16'sd14;

            b3_real_reg <= 16'sd15;
            b3_imag_reg <= 16'sd16;

        end
        else begin

            a0_real_reg <= a0_real_reg + 16'sd1;
            a0_imag_reg <= a0_imag_reg + 16'sd2;

            a1_real_reg <= a1_real_reg + 16'sd3;
            a1_imag_reg <= a1_imag_reg + 16'sd4;

            a2_real_reg <= a2_real_reg + 16'sd5;
            a2_imag_reg <= a2_imag_reg + 16'sd6;

            a3_real_reg <= a3_real_reg + 16'sd7;
            a3_imag_reg <= a3_imag_reg + 16'sd8;

            b0_real_reg <= b0_real_reg + 16'sd9;
            b0_imag_reg <= b0_imag_reg + 16'sd10;

            b1_real_reg <= b1_real_reg + 16'sd11;
            b1_imag_reg <= b1_imag_reg + 16'sd12;

            b2_real_reg <= b2_real_reg + 16'sd13;
            b2_imag_reg <= b2_imag_reg + 16'sd14;

            b3_real_reg <= b3_real_reg + 16'sd15;
            b3_imag_reg <= b3_imag_reg + 16'sd16;

        end
    end


    // ============================================================
    // 16 complex outputs from the 4x4 systolic array
    // ============================================================

    wire signed [ACC_WIDTH-1:0] c00_real;
    wire signed [ACC_WIDTH-1:0] c00_imag;

    wire signed [ACC_WIDTH-1:0] c01_real;
    wire signed [ACC_WIDTH-1:0] c01_imag;

    wire signed [ACC_WIDTH-1:0] c02_real;
    wire signed [ACC_WIDTH-1:0] c02_imag;

    wire signed [ACC_WIDTH-1:0] c03_real;
    wire signed [ACC_WIDTH-1:0] c03_imag;


    wire signed [ACC_WIDTH-1:0] c10_real;
    wire signed [ACC_WIDTH-1:0] c10_imag;

    wire signed [ACC_WIDTH-1:0] c11_real;
    wire signed [ACC_WIDTH-1:0] c11_imag;

    wire signed [ACC_WIDTH-1:0] c12_real;
    wire signed [ACC_WIDTH-1:0] c12_imag;

    wire signed [ACC_WIDTH-1:0] c13_real;
    wire signed [ACC_WIDTH-1:0] c13_imag;


    wire signed [ACC_WIDTH-1:0] c20_real;
    wire signed [ACC_WIDTH-1:0] c20_imag;

    wire signed [ACC_WIDTH-1:0] c21_real;
    wire signed [ACC_WIDTH-1:0] c21_imag;

    wire signed [ACC_WIDTH-1:0] c22_real;
    wire signed [ACC_WIDTH-1:0] c22_imag;

    wire signed [ACC_WIDTH-1:0] c23_real;
    wire signed [ACC_WIDTH-1:0] c23_imag;


    wire signed [ACC_WIDTH-1:0] c30_real;
    wire signed [ACC_WIDTH-1:0] c30_imag;

    wire signed [ACC_WIDTH-1:0] c31_real;
    wire signed [ACC_WIDTH-1:0] c31_imag;

    wire signed [ACC_WIDTH-1:0] c32_real;
    wire signed [ACC_WIDTH-1:0] c32_imag;

    wire signed [ACC_WIDTH-1:0] c33_real;
    wire signed [ACC_WIDTH-1:0] c33_imag;


    // ============================================================
    // Conventional 4x4 complex systolic array
    // ============================================================

    complex_systolic_array_4x4_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) DUT (

        .clk(clk),
        .reset(reset),

        // --------------------------------------------------------
        // A matrix streams
        // --------------------------------------------------------

        .a0_real_in(a0_real_reg),
        .a0_imag_in(a0_imag_reg),

        .a1_real_in(a1_real_reg),
        .a1_imag_in(a1_imag_reg),

        .a2_real_in(a2_real_reg),
        .a2_imag_in(a2_imag_reg),

        .a3_real_in(a3_real_reg),
        .a3_imag_in(a3_imag_reg),

        // --------------------------------------------------------
        // B matrix streams
        // --------------------------------------------------------

        .b0_real_in(b0_real_reg),
        .b0_imag_in(b0_imag_reg),

        .b1_real_in(b1_real_reg),
        .b1_imag_in(b1_imag_reg),

        .b2_real_in(b2_real_reg),
        .b2_imag_in(b2_imag_reg),

        .b3_real_in(b3_real_reg),
        .b3_imag_in(b3_imag_reg),

        // --------------------------------------------------------
        // Matrix outputs
        // --------------------------------------------------------

        .c00_real(c00_real),
        .c00_imag(c00_imag),

        .c01_real(c01_real),
        .c01_imag(c01_imag),

        .c02_real(c02_real),
        .c02_imag(c02_imag),

        .c03_real(c03_real),
        .c03_imag(c03_imag),

        .c10_real(c10_real),
        .c10_imag(c10_imag),

        .c11_real(c11_real),
        .c11_imag(c11_imag),

        .c12_real(c12_real),
        .c12_imag(c12_imag),

        .c13_real(c13_real),
        .c13_imag(c13_imag),

        .c20_real(c20_real),
        .c20_imag(c20_imag),

        .c21_real(c21_real),
        .c21_imag(c21_imag),

        .c22_real(c22_real),
        .c22_imag(c22_imag),

        .c23_real(c23_real),
        .c23_imag(c23_imag),

        .c30_real(c30_real),
        .c30_imag(c30_imag),

        .c31_real(c31_real),
        .c31_imag(c31_imag),

        .c32_real(c32_real),
        .c32_imag(c32_imag),

        .c33_real(c33_real),
        .c33_imag(c33_imag)
    );


    // ============================================================
    // Checksum
    //
    // Every real and imaginary output is included.
    //
    // This forces Vivado to retain all 16 PEs and their arithmetic.
    // ============================================================

    assign checksum =
          c00_real ^ c00_imag
        ^ c01_real ^ c01_imag
        ^ c02_real ^ c02_imag
        ^ c03_real ^ c03_imag

        ^ c10_real ^ c10_imag
        ^ c11_real ^ c11_imag
        ^ c12_real ^ c12_imag
        ^ c13_real ^ c13_imag

        ^ c20_real ^ c20_imag
        ^ c21_real ^ c21_imag
        ^ c22_real ^ c22_imag
        ^ c23_real ^ c23_imag

        ^ c30_real ^ c30_imag
        ^ c31_real ^ c31_imag
        ^ c32_real ^ c32_imag
        ^ c33_real ^ c33_imag;

endmodule