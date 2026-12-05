`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 19:18:18
// Design Name: 
// Module Name: tb_complex_systolic_array_4x4_fixed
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

module tb_complex_systolic_array_4x4_fixed;

    parameter DATA_WIDTH = 16;
    parameter FRAC_WIDTH = 12;
    parameter ACC_WIDTH  = 40;

    reg clk;
    reg reset;

    // ====================================================
    // A inputs
    // ====================================================

    reg signed [DATA_WIDTH-1:0] a0_real_in;
    reg signed [DATA_WIDTH-1:0] a0_imag_in;

    reg signed [DATA_WIDTH-1:0] a1_real_in;
    reg signed [DATA_WIDTH-1:0] a1_imag_in;

    reg signed [DATA_WIDTH-1:0] a2_real_in;
    reg signed [DATA_WIDTH-1:0] a2_imag_in;

    reg signed [DATA_WIDTH-1:0] a3_real_in;
    reg signed [DATA_WIDTH-1:0] a3_imag_in;

    // ====================================================
    // B inputs
    // ====================================================

    reg signed [DATA_WIDTH-1:0] b0_real_in;
    reg signed [DATA_WIDTH-1:0] b0_imag_in;

    reg signed [DATA_WIDTH-1:0] b1_real_in;
    reg signed [DATA_WIDTH-1:0] b1_imag_in;

    reg signed [DATA_WIDTH-1:0] b2_real_in;
    reg signed [DATA_WIDTH-1:0] b2_imag_in;

    reg signed [DATA_WIDTH-1:0] b3_real_in;
    reg signed [DATA_WIDTH-1:0] b3_imag_in;

    // ====================================================
    // Outputs
    // ====================================================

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


    // ====================================================
    // DUT
    // ====================================================

    complex_systolic_array_4x4_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) DUT (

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


    // ====================================================
    // Clock
    // ====================================================

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end


    // ====================================================
    // Test
    //
    // A = B =
    //
    // [ 1+j1  2+j1  3+j1  4+j1 ]
    // [ 1+j2  2+j2  3+j2  4+j2 ]
    // [ 1+j3  2+j3  3+j3  4+j3 ]
    // [ 1+j4  2+j4  3+j4  4+j4 ]
    //
    // Expected:
    //
    //  0+j34   10+j38   20+j42   30+j46
    // -10+j38   0+j46   10+j54   20+j62
    // -20+j42 -10+j54    0+j66   10+j78
    // -30+j46 -20+j62  -10+j78    0+j94
    //
    // Q4.12 scale = 4096
    // ====================================================

    initial begin

        // ------------------------------------------------
        // Reset
        // ------------------------------------------------

        reset = 1;

        a0_real_in = 0;
        a0_imag_in = 0;

        a1_real_in = 0;
        a1_imag_in = 0;

        a2_real_in = 0;
        a2_imag_in = 0;

        a3_real_in = 0;
        a3_imag_in = 0;

        b0_real_in = 0;
        b0_imag_in = 0;

        b1_real_in = 0;
        b1_imag_in = 0;

        b2_real_in = 0;
        b2_imag_in = 0;

        b3_real_in = 0;
        b3_imag_in = 0;

        #20;

        reset = 0;


        // =================================================
        // CYCLE 1
        //
        // A0: 1+j1
        // B0: 1+j1
        // =================================================

        a0_real_in = 4096;
        a0_imag_in = 4096;

        a1_real_in = 0;
        a1_imag_in = 0;

        a2_real_in = 0;
        a2_imag_in = 0;

        a3_real_in = 0;
        a3_imag_in = 0;

        b0_real_in = 4096;
        b0_imag_in = 4096;

        b1_real_in = 0;
        b1_imag_in = 0;

        b2_real_in = 0;
        b2_imag_in = 0;

        b3_real_in = 0;
        b3_imag_in = 0;

        #10;


        // =================================================
        // CYCLE 2
        // =================================================

        a0_real_in = 8192;
        a0_imag_in = 4096;

        a1_real_in = 4096;
        a1_imag_in = 8192;

        a2_real_in = 0;
        a2_imag_in = 0;

        a3_real_in = 0;
        a3_imag_in = 0;

        b0_real_in = 4096;
        b0_imag_in = 8192;

        b1_real_in = 8192;
        b1_imag_in = 4096;

        b2_real_in = 0;
        b2_imag_in = 0;

        b3_real_in = 0;
        b3_imag_in = 0;

        #10;


        // =================================================
        // CYCLE 3
        // =================================================

        a0_real_in = 12288;
        a0_imag_in = 4096;

        a1_real_in = 8192;
        a1_imag_in = 8192;

        a2_real_in = 4096;
        a2_imag_in = 12288;

        a3_real_in = 0;
        a3_imag_in = 0;

        b0_real_in = 4096;
        b0_imag_in = 12288;

        b1_real_in = 8192;
        b1_imag_in = 8192;

        b2_real_in = 12288;
        b2_imag_in = 4096;

        b3_real_in = 0;
        b3_imag_in = 0;

        #10;


        // =================================================
        // CYCLE 4
        // =================================================

        a0_real_in = 16384;
        a0_imag_in = 4096;

        a1_real_in = 12288;
        a1_imag_in = 8192;

        a2_real_in = 8192;
        a2_imag_in = 12288;

        a3_real_in = 4096;
        a3_imag_in = 16384;

        b0_real_in = 4096;
        b0_imag_in = 16384;

        b1_real_in = 8192;
        b1_imag_in = 12288;

        b2_real_in = 12288;
        b2_imag_in = 8192;

        b3_real_in = 16384;
        b3_imag_in = 4096;

        #10;


        // =================================================
        // CYCLE 5
        // =================================================

        a0_real_in = 0;
        a0_imag_in = 0;

        a1_real_in = 16384;
        a1_imag_in = 8192;

        a2_real_in = 12288;
        a2_imag_in = 12288;

        a3_real_in = 8192;
        a3_imag_in = 16384;

        b0_real_in = 0;
        b0_imag_in = 0;

        b1_real_in = 8192;
        b1_imag_in = 16384;

        b2_real_in = 12288;
        b2_imag_in = 12288;

        b3_real_in = 16384;
        b3_imag_in = 8192;

        #10;


        // =================================================
        // CYCLE 6
        // =================================================

        a0_real_in = 0;
        a0_imag_in = 0;

        a1_real_in = 0;
        a1_imag_in = 0;

        a2_real_in = 16384;
        a2_imag_in = 12288;

        a3_real_in = 12288;
        a3_imag_in = 16384;

        b0_real_in = 0;
        b0_imag_in = 0;

        b1_real_in = 0;
        b1_imag_in = 0;

        b2_real_in = 12288;
        b2_imag_in = 16384;

        b3_real_in = 16384;
        b3_imag_in = 12288;

        #10;


        // =================================================
        // CYCLE 7
        // =================================================

        a0_real_in = 0;
        a0_imag_in = 0;

        a1_real_in = 0;
        a1_imag_in = 0;

        a2_real_in = 0;
        a2_imag_in = 0;

        a3_real_in = 16384;
        a3_imag_in = 16384;

        b0_real_in = 0;
        b0_imag_in = 0;

        b1_real_in = 0;
        b1_imag_in = 0;

        b2_real_in = 0;
        b2_imag_in = 0;

        b3_real_in = 16384;
        b3_imag_in = 16384;

        #10;


        // =================================================
        // FLUSH
        // =================================================

        a0_real_in = 0;
        a0_imag_in = 0;

        a1_real_in = 0;
        a1_imag_in = 0;

        a2_real_in = 0;
        a2_imag_in = 0;

        a3_real_in = 0;
        a3_imag_in = 0;

        b0_real_in = 0;
        b0_imag_in = 0;

        b1_real_in = 0;
        b1_imag_in = 0;

        b2_real_in = 0;
        b2_imag_in = 0;

        b3_real_in = 0;
        b3_imag_in = 0;

        #10;
        #10;
        #10;
        #10;
        #10;


        // =================================================
        // DISPLAY RESULTS
        // =================================================

        $display("");
        $display("=============================================");
        $display(" FIXED-POINT 4x4 GAUSS SYSTOLIC ARRAY");
        $display("=============================================");

        $display("");
        $display("Expected matrix:");
        $display("  0+j34    10+j38    20+j42    30+j46");
        $display("-10+j38     0+j46    10+j54    20+j62");
        $display("-20+j42   -10+j54     0+j66    10+j78");
        $display("-30+j46   -20+j62   -10+j78     0+j94");

        $display("");
        $display("Hardware matrix:");

        $display("%0d + j%0d    %0d + j%0d    %0d + j%0d    %0d + j%0d",
            c00_real, c00_imag,
            c01_real, c01_imag,
            c02_real, c02_imag,
            c03_real, c03_imag);

        $display("%0d + j%0d    %0d + j%0d    %0d + j%0d    %0d + j%0d",
            c10_real, c10_imag,
            c11_real, c11_imag,
            c12_real, c12_imag,
            c13_real, c13_imag);

        $display("%0d + j%0d    %0d + j%0d    %0d + j%0d    %0d + j%0d",
            c20_real, c20_imag,
            c21_real, c21_imag,
            c22_real, c22_imag,
            c23_real, c23_imag);

        $display("%0d + j%0d    %0d + j%0d    %0d + j%0d    %0d + j%0d",
            c30_real, c30_imag,
            c31_real, c31_imag,
            c32_real, c32_imag,
            c33_real, c33_imag);


        // =================================================
        // PASS / FAIL
        //
        // Expected values are multiplied by 4096 because
        // the outputs are in Q4.12.
        // =================================================

        if (
            (c00_real == 0) &&
            (c00_imag == 34*4096) &&

            (c01_real == 10*4096) &&
            (c01_imag == 38*4096) &&

            (c02_real == 20*4096) &&
            (c02_imag == 42*4096) &&

            (c03_real == 30*4096) &&
            (c03_imag == 46*4096) &&

            (c10_real == -10*4096) &&
            (c10_imag == 38*4096) &&

            (c11_real == 0) &&
            (c11_imag == 46*4096) &&

            (c12_real == 10*4096) &&
            (c12_imag == 54*4096) &&

            (c13_real == 20*4096) &&
            (c13_imag == 62*4096) &&

            (c20_real == -20*4096) &&
            (c20_imag == 42*4096) &&

            (c21_real == -10*4096) &&
            (c21_imag == 54*4096) &&

            (c22_real == 0) &&
            (c22_imag == 66*4096) &&

            (c23_real == 10*4096) &&
            (c23_imag == 78*4096) &&

            (c30_real == -30*4096) &&
            (c30_imag == 46*4096) &&

            (c31_real == -20*4096) &&
            (c31_imag == 62*4096) &&

            (c32_real == -10*4096) &&
            (c32_imag == 78*4096) &&

            (c33_real == 0) &&
            (c33_imag == 94*4096)
        ) begin

            $display("");
            $display("=============================================");
            $display("RESULT = PASS");
            $display("=============================================");

        end
        else begin

            $display("");
            $display("=============================================");
            $display("RESULT = FAIL");
            $display("=============================================");

        end


        #20;

        $finish;

    end

endmodule
