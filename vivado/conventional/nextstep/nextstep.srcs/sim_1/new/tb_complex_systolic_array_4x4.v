`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 18:41:49
// Design Name: 
// Module Name: tb_complex_systolic_array_4x4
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

module tb_complex_systolic_array_4x4;

    reg clk;
    reg reset;

    reg signed [15:0] a0_real_in, a0_imag_in;
    reg signed [15:0] a1_real_in, a1_imag_in;
    reg signed [15:0] a2_real_in, a2_imag_in;
    reg signed [15:0] a3_real_in, a3_imag_in;

    reg signed [15:0] b0_real_in, b0_imag_in;
    reg signed [15:0] b1_real_in, b1_imag_in;
    reg signed [15:0] b2_real_in, b2_imag_in;
    reg signed [15:0] b3_real_in, b3_imag_in;

    wire signed [31:0] c00_real, c00_imag;
    wire signed [31:0] c01_real, c01_imag;
    wire signed [31:0] c02_real, c02_imag;
    wire signed [31:0] c03_real, c03_imag;

    wire signed [31:0] c10_real, c10_imag;
    wire signed [31:0] c11_real, c11_imag;
    wire signed [31:0] c12_real, c12_imag;
    wire signed [31:0] c13_real, c13_imag;

    wire signed [31:0] c20_real, c20_imag;
    wire signed [31:0] c21_real, c21_imag;
    wire signed [31:0] c22_real, c22_imag;
    wire signed [31:0] c23_real, c23_imag;

    wire signed [31:0] c30_real, c30_imag;
    wire signed [31:0] c31_real, c31_imag;
    wire signed [31:0] c32_real, c32_imag;
    wire signed [31:0] c33_real, c33_imag;


    complex_systolic_array_4x4 dut (
        .clk(clk),
        .reset(reset),

        .a0_real_in(a0_real_in),
        .a0_imag_in(a0_imag_in),
        .a1_real_in(a1_real_in),
        .a1_imag_in(a1_imag_in),
        .a2_real_in(a2_real_in),
        .a2_imag_in(a2_imag_in),
        .a3_real_in(a3_real_in),
        .a3_imag_in(a3_imag_in),

        .b0_real_in(b0_real_in),
        .b0_imag_in(b0_imag_in),
        .b1_real_in(b1_real_in),
        .b1_imag_in(b1_imag_in),
        .b2_real_in(b2_real_in),
        .b2_imag_in(b2_imag_in),
        .b3_real_in(b3_real_in),
        .b3_imag_in(b3_imag_in),

        .c00_real(c00_real), .c00_imag(c00_imag),
        .c01_real(c01_real), .c01_imag(c01_imag),
        .c02_real(c02_real), .c02_imag(c02_imag),
        .c03_real(c03_real), .c03_imag(c03_imag),

        .c10_real(c10_real), .c10_imag(c10_imag),
        .c11_real(c11_real), .c11_imag(c11_imag),
        .c12_real(c12_real), .c12_imag(c12_imag),
        .c13_real(c13_real), .c13_imag(c13_imag),

        .c20_real(c20_real), .c20_imag(c20_imag),
        .c21_real(c21_real), .c21_imag(c21_imag),
        .c22_real(c22_real), .c22_imag(c22_imag),
        .c23_real(c23_real), .c23_imag(c23_imag),

        .c30_real(c30_real), .c30_imag(c30_imag),
        .c31_real(c31_real), .c31_imag(c31_imag),
        .c32_real(c32_real), .c32_imag(c32_imag),
        .c33_real(c33_real), .c33_imag(c33_imag)
    );

    always #5 clk = ~clk;


    initial begin

        clk = 0;
        reset = 1;

        a0_real_in = 0; a0_imag_in = 0;
        a1_real_in = 0; a1_imag_in = 0;
        a2_real_in = 0; a2_imag_in = 0;
        a3_real_in = 0; a3_imag_in = 0;

        b0_real_in = 0; b0_imag_in = 0;
        b1_real_in = 0; b1_imag_in = 0;
        b2_real_in = 0; b2_imag_in = 0;
        b3_real_in = 0; b3_imag_in = 0;

        // Reset
        #12;
        reset = 0;


        // =====================================================
        // CYCLE 1
        // =====================================================

        a0_real_in = 1; a0_imag_in = 1;
        a1_real_in = 0; a1_imag_in = 0;
        a2_real_in = 0; a2_imag_in = 0;
        a3_real_in = 0; a3_imag_in = 0;

        b0_real_in = 1; b0_imag_in = 1;
        b1_real_in = 0; b1_imag_in = 0;
        b2_real_in = 0; b2_imag_in = 0;
        b3_real_in = 0; b3_imag_in = 0;

        #10;


        // =====================================================
        // CYCLE 2
        // =====================================================

        a0_real_in = 2; a0_imag_in = 1;
        a1_real_in = 1; a1_imag_in = 2;
        a2_real_in = 0; a2_imag_in = 0;
        a3_real_in = 0; a3_imag_in = 0;

        b0_real_in = 1; b0_imag_in = 2;
        b1_real_in = 2; b1_imag_in = 1;
        b2_real_in = 0; b2_imag_in = 0;
        b3_real_in = 0; b3_imag_in = 0;

        #10;


        // =====================================================
        // CYCLE 3
        // =====================================================

        a0_real_in = 3; a0_imag_in = 1;
        a1_real_in = 2; a1_imag_in = 2;
        a2_real_in = 1; a2_imag_in = 3;
        a3_real_in = 0; a3_imag_in = 0;

        b0_real_in = 1; b0_imag_in = 3;
        b1_real_in = 2; b1_imag_in = 2;
        b2_real_in = 3; b2_imag_in = 1;
        b3_real_in = 0; b3_imag_in = 0;

        #10;


        // =====================================================
        // CYCLE 4
        // =====================================================

        a0_real_in = 4; a0_imag_in = 1;
        a1_real_in = 3; a1_imag_in = 2;
        a2_real_in = 2; a2_imag_in = 3;
        a3_real_in = 1; a3_imag_in = 4;

        b0_real_in = 1; b0_imag_in = 4;
        b1_real_in = 2; b1_imag_in = 3;
        b2_real_in = 3; b2_imag_in = 2;
        b3_real_in = 4; b3_imag_in = 1;

        #10;


        // =====================================================
        // CYCLE 5
        // =====================================================

        a0_real_in = 0; a0_imag_in = 0;
        a1_real_in = 4; a1_imag_in = 2;
        a2_real_in = 3; a2_imag_in = 3;
        a3_real_in = 2; a3_imag_in = 4;

        b0_real_in = 0; b0_imag_in = 0;
        b1_real_in = 2; b1_imag_in = 4;
        b2_real_in = 3; b2_imag_in = 3;
        b3_real_in = 4; b3_imag_in = 2;

        // IMPORTANT:
        // The B streams have already completed their four
        // values by cycle 4. Therefore cycle 5 onward is zero.
        //
        // A row 1/2/3 still needs to finish propagating.

        #10;


        // =====================================================
        // CYCLE 6
        // =====================================================

        a0_real_in = 0; a0_imag_in = 0;
        a1_real_in = 0; a1_imag_in = 0;
        a2_real_in = 4; a2_imag_in = 3;
        a3_real_in = 3; a3_imag_in = 4;

        b0_real_in = 0; b0_imag_in = 0;
        b1_real_in = 0; b1_imag_in = 0;
        b2_real_in = 3; b2_imag_in = 4;
        b3_real_in = 4; b3_imag_in = 3;

        #10;


        // =====================================================
        // CYCLE 7
        // =====================================================

        a0_real_in = 0; a0_imag_in = 0;
        a1_real_in = 0; a1_imag_in = 0;
        a2_real_in = 0; a2_imag_in = 0;
        a3_real_in = 4; a3_imag_in = 4;

        b0_real_in = 0; b0_imag_in = 0;
        b1_real_in = 0; b1_imag_in = 0;
        b2_real_in = 0; b2_imag_in = 0;
        b3_real_in = 4; b3_imag_in = 4;

        #10;


        // =====================================================
        // FLUSH
        // =====================================================

        a0_real_in = 0; a0_imag_in = 0;
        a1_real_in = 0; a1_imag_in = 0;
        a2_real_in = 0; a2_imag_in = 0;
        a3_real_in = 0; a3_imag_in = 0;

        b0_real_in = 0; b0_imag_in = 0;
        b1_real_in = 0; b1_imag_in = 0;
        b2_real_in = 0; b2_imag_in = 0;
        b3_real_in = 0; b3_imag_in = 0;

        #50;


        // =====================================================
        // DISPLAY
        // =====================================================

        $display("==========================================");
        $display("4x4 COMPLEX GAUSS SYSTOLIC ARRAY");
        $display("==========================================");

        $display("%d+j%d   %d+j%d   %d+j%d   %d+j%d",
                 c00_real,c00_imag,
                 c01_real,c01_imag,
                 c02_real,c02_imag,
                 c03_real,c03_imag);

        $display("%d+j%d   %d+j%d   %d+j%d   %d+j%d",
                 c10_real,c10_imag,
                 c11_real,c11_imag,
                 c12_real,c12_imag,
                 c13_real,c13_imag);

        $display("%d+j%d   %d+j%d   %d+j%d   %d+j%d",
                 c20_real,c20_imag,
                 c21_real,c21_imag,
                 c22_real,c22_imag,
                 c23_real,c23_imag);

        $display("%d+j%d   %d+j%d   %d+j%d   %d+j%d",
                 c30_real,c30_imag,
                 c31_real,c31_imag,
                 c32_real,c32_imag,
                 c33_real,c33_imag);


        // =====================================================
        // PASS / FAIL
        // =====================================================

        if (
            (c00_real == 0)   && (c00_imag == 34) &&
            (c01_real == 10)  && (c01_imag == 38) &&
            (c02_real == 20)  && (c02_imag == 42) &&
            (c03_real == 30)  && (c03_imag == 46) &&

            (c10_real == -10) && (c10_imag == 38) &&
            (c11_real == 0)   && (c11_imag == 46) &&
            (c12_real == 10)  && (c12_imag == 54) &&
            (c13_real == 20)  && (c13_imag == 62) &&

            (c20_real == -20) && (c20_imag == 42) &&
            (c21_real == -10) && (c21_imag == 54) &&
            (c22_real == 0)   && (c22_imag == 66) &&
            (c23_real == 10)  && (c23_imag == 78) &&

            (c30_real == -30) && (c30_imag == 46) &&
            (c31_real == -20) && (c31_imag == 62) &&
            (c32_real == -10) && (c32_imag == 78) &&
            (c33_real == 0)   && (c33_imag == 94)
        ) begin

            $display("RESULT = PASS");

        end else begin

            $display("RESULT = FAIL");

        end

        $finish;

    end

endmodule
