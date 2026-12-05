`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.10.2026 22:08:15
// Design Name: 
// Module Name: tb_complex_systolic_array_4x4_conventional_fixed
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

module tb_complex_systolic_array_4x4_conventional_fixed;

    parameter DATA_WIDTH = 16;
    parameter FRAC_WIDTH = 12;
    parameter ACC_WIDTH  = 40;

    reg clk;
    reg reset;

    // ============================================================
    // A inputs
    // ============================================================

    reg signed [DATA_WIDTH-1:0] a0_real_in;
    reg signed [DATA_WIDTH-1:0] a0_imag_in;

    reg signed [DATA_WIDTH-1:0] a1_real_in;
    reg signed [DATA_WIDTH-1:0] a1_imag_in;

    reg signed [DATA_WIDTH-1:0] a2_real_in;
    reg signed [DATA_WIDTH-1:0] a2_imag_in;

    reg signed [DATA_WIDTH-1:0] a3_real_in;
    reg signed [DATA_WIDTH-1:0] a3_imag_in;

    // ============================================================
    // B inputs
    // ============================================================

    reg signed [DATA_WIDTH-1:0] b0_real_in;
    reg signed [DATA_WIDTH-1:0] b0_imag_in;

    reg signed [DATA_WIDTH-1:0] b1_real_in;
    reg signed [DATA_WIDTH-1:0] b1_imag_in;

    reg signed [DATA_WIDTH-1:0] b2_real_in;
    reg signed [DATA_WIDTH-1:0] b2_imag_in;

    reg signed [DATA_WIDTH-1:0] b3_real_in;
    reg signed [DATA_WIDTH-1:0] b3_imag_in;

    // ============================================================
    // Outputs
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
    // DUT
    // ============================================================

    complex_systolic_array_4x4_conventional_fixed #(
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


    // ============================================================
    // CLOCK
    // ============================================================

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end


    // ============================================================
    // TEST
    // ============================================================

    initial begin

        // --------------------------------------------------------
        // Initial values
        // --------------------------------------------------------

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

        // ========================================================
        // Input skew
        //
        // A:
        //
        // Row 0: cycles 1-4
        // Row 1: cycles 2-5
        // Row 2: cycles 3-6
        // Row 3: cycles 4-7
        //
        // B:
        //
        // Column 0: cycles 1-4
        // Column 1: cycles 2-5
        // Column 2: cycles 3-6
        // Column 3: cycles 4-7
        // ========================================================


        // --------------------------------------------------------
        // Cycle 1
        // --------------------------------------------------------

        @(negedge clk);

        a0_real_in = 1 * 4096;
        a0_imag_in = 1 * 4096;

        a1_real_in = 0;
        a1_imag_in = 0;

        a2_real_in = 0;
        a2_imag_in = 0;

        a3_real_in = 0;
        a3_imag_in = 0;

        b0_real_in = 1 * 4096;
        b0_imag_in = 1 * 4096;

        b1_real_in = 0;
        b1_imag_in = 0;

        b2_real_in = 0;
        b2_imag_in = 0;

        b3_real_in = 0;
        b3_imag_in = 0;


        // --------------------------------------------------------
        // Cycle 2
        // --------------------------------------------------------

        @(negedge clk);

        a0_real_in = 2 * 4096;
        a0_imag_in = 1 * 4096;

        a1_real_in = 1 * 4096;
        a1_imag_in = 2 * 4096;

        a2_real_in = 0;
        a2_imag_in = 0;

        a3_real_in = 0;
        a3_imag_in = 0;

        b0_real_in = 1 * 4096;
        b0_imag_in = 2 * 4096;

        b1_real_in = 2 * 4096;
        b1_imag_in = 1 * 4096;

        b2_real_in = 0;
        b2_imag_in = 0;

        b3_real_in = 0;
        b3_imag_in = 0;


        // --------------------------------------------------------
        // Cycle 3
        // --------------------------------------------------------

        @(negedge clk);

        a0_real_in = 3 * 4096;
        a0_imag_in = 1 * 4096;

        a1_real_in = 2 * 4096;
        a1_imag_in = 2 * 4096;

        a2_real_in = 1 * 4096;
        a2_imag_in = 3 * 4096;

        a3_real_in = 0;
        a3_imag_in = 0;

        b0_real_in = 1 * 4096;
        b0_imag_in = 3 * 4096;

        b1_real_in = 2 * 4096;
        b1_imag_in = 2 * 4096;

        b2_real_in = 3 * 4096;
        b2_imag_in = 1 * 4096;

        b3_real_in = 0;
        b3_imag_in = 0;


        // --------------------------------------------------------
        // Cycle 4
        // --------------------------------------------------------

        @(negedge clk);

        a0_real_in = 4 * 4096;
        a0_imag_in = 1 * 4096;

        a1_real_in = 3 * 4096;
        a1_imag_in = 2 * 4096;

        a2_real_in = 2 * 4096;
        a2_imag_in = 3 * 4096;

        a3_real_in = 1 * 4096;
        a3_imag_in = 4 * 4096;

        b0_real_in = 1 * 4096;
        b0_imag_in = 4 * 4096;

        b1_real_in = 2 * 4096;
        b1_imag_in = 3 * 4096;

        b2_real_in = 3 * 4096;
        b2_imag_in = 2 * 4096;

        b3_real_in = 4 * 4096;
        b3_imag_in = 1 * 4096;


        // --------------------------------------------------------
        // Cycle 5
        // --------------------------------------------------------

        @(negedge clk);

        a0_real_in = 0;
        a0_imag_in = 0;

        a1_real_in = 4 * 4096;
        a1_imag_in = 2 * 4096;

        a2_real_in = 3 * 4096;
        a2_imag_in = 3 * 4096;

        a3_real_in = 2 * 4096;
        a3_imag_in = 4 * 4096;

        b0_real_in = 0;
        b0_imag_in = 0;

        b1_real_in = 2 * 4096;
        b1_imag_in = 4 * 4096;

        b2_real_in = 3 * 4096;
        b2_imag_in = 3 * 4096;

        b3_real_in = 4 * 4096;
        b3_imag_in = 2 * 4096;


        // --------------------------------------------------------
        // Cycle 6
        // --------------------------------------------------------

        @(negedge clk);

        a0_real_in = 0;
        a0_imag_in = 0;

        a1_real_in = 0;
        a1_imag_in = 0;

        a2_real_in = 4 * 4096;
        a2_imag_in = 3 * 4096;

        a3_real_in = 3 * 4096;
        a3_imag_in = 4 * 4096;

        b0_real_in = 0;
        b0_imag_in = 0;

        b1_real_in = 0;
        b1_imag_in = 0;

        b2_real_in = 3 * 4096;
        b2_imag_in = 4 * 4096;

        b3_real_in = 4 * 4096;
        b3_imag_in = 3 * 4096;


        // --------------------------------------------------------
        // Cycle 7
        // --------------------------------------------------------

        @(negedge clk);

        a0_real_in = 0;
        a0_imag_in = 0;

        a1_real_in = 0;
        a1_imag_in = 0;

        a2_real_in = 0;
        a2_imag_in = 0;

        a3_real_in = 4 * 4096;
        a3_imag_in = 4 * 4096;

        b0_real_in = 0;
        b0_imag_in = 0;

        b1_real_in = 0;
        b1_imag_in = 0;

        b2_real_in = 0;
        b2_imag_in = 0;

        b3_real_in = 4 * 4096;
        b3_imag_in = 4 * 4096;


        // --------------------------------------------------------
        // Flush cycles
        // --------------------------------------------------------

        repeat (10) begin
            @(negedge clk);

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
        end


        // ========================================================
        // Display results
        // ========================================================

        #10;

        $display("");
        $display("====================================================");
        $display("   CONVENTIONAL FIXED-POINT 4x4 SYSTOLIC TEST");
        $display("====================================================");
        $display("");

        $display("Result matrix:");
        $display("");

        $display("%0d + j%0d    %0d + j%0d    %0d + j%0d    %0d + j%0d",
            $signed(c00_real) / 4096,
            $signed(c00_imag) / 4096,
            $signed(c01_real) / 4096,
            $signed(c01_imag) / 4096,
            $signed(c02_real) / 4096,
            $signed(c02_imag) / 4096,
            $signed(c03_real) / 4096,
            $signed(c03_imag) / 4096
        );

        $display("%0d + j%0d    %0d + j%0d    %0d + j%0d    %0d + j%0d",
            $signed(c10_real) / 4096,
            $signed(c10_imag) / 4096,
            $signed(c11_real) / 4096,
            $signed(c11_imag) / 4096,
            $signed(c12_real) / 4096,
            $signed(c12_imag) / 4096,
            $signed(c13_real) / 4096,
            $signed(c13_imag) / 4096
        );

        $display("%0d + j%0d    %0d + j%0d    %0d + j%0d    %0d + j%0d",
            $signed(c20_real) / 4096,
            $signed(c20_imag) / 4096,
            $signed(c21_real) / 4096,
            $signed(c21_imag) / 4096,
            $signed(c22_real) / 4096,
            $signed(c22_imag) / 4096,
            $signed(c23_real) / 4096,
            $signed(c23_imag) / 4096
        );

        $display("%0d + j%0d    %0d + j%0d    %0d + j%0d    %0d + j%0d",
            $signed(c30_real) / 4096,
            $signed(c30_imag) / 4096,
            $signed(c31_real) / 4096,
            $signed(c31_imag) / 4096,
            $signed(c32_real) / 4096,
            $signed(c32_imag) / 4096,
            $signed(c33_real) / 4096,
            $signed(c33_imag) / 4096
        );


        // ========================================================
        // PASS / FAIL
        // ========================================================

        if (
            ($signed(c00_real) == 0*4096) &&
            ($signed(c00_imag) == 34*4096) &&

            ($signed(c01_real) == 10*4096) &&
            ($signed(c01_imag) == 38*4096) &&

            ($signed(c02_real) == 20*4096) &&
            ($signed(c02_imag) == 42*4096) &&

            ($signed(c03_real) == 30*4096) &&
            ($signed(c03_imag) == 46*4096) &&

            ($signed(c10_real) == -10*4096) &&
            ($signed(c10_imag) == 38*4096) &&

            ($signed(c11_real) == 0*4096) &&
            ($signed(c11_imag) == 46*4096) &&

            ($signed(c12_real) == 10*4096) &&
            ($signed(c12_imag) == 54*4096) &&

            ($signed(c13_real) == 20*4096) &&
            ($signed(c13_imag) == 62*4096) &&

            ($signed(c20_real) == -20*4096) &&
            ($signed(c20_imag) == 42*4096) &&

            ($signed(c21_real) == -10*4096) &&
            ($signed(c21_imag) == 54*4096) &&

            ($signed(c22_real) == 0*4096) &&
            ($signed(c22_imag) == 66*4096) &&

            ($signed(c23_real) == 10*4096) &&
            ($signed(c23_imag) == 78*4096) &&

            ($signed(c30_real) == -30*4096) &&
            ($signed(c30_imag) == 46*4096) &&

            ($signed(c31_real) == -20*4096) &&
            ($signed(c31_imag) == 62*4096) &&

            ($signed(c32_real) == -10*4096) &&
            ($signed(c32_imag) == 78*4096) &&

            ($signed(c33_real) == 0*4096) &&
            ($signed(c33_imag) == 94*4096)
        ) begin

            $display("");
            $display("====================================================");
            $display("RESULT = PASS");
            $display("Conventional Q4.12 array matches expected result.");
            $display("====================================================");

        end
        else begin

            $display("");
            $display("====================================================");
            $display("RESULT = FAIL");
            $display("Conventional array does NOT match expected result.");
            $display("====================================================");

        end

        #20;

        $finish;

    end

endmodule
