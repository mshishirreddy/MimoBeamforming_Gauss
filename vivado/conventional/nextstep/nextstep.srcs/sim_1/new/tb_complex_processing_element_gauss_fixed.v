`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 19:11:45
// Design Name: 
// Module Name: tb_complex_processing_element_gauss_fixed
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

module tb_complex_processing_element_gauss_fixed;

    parameter DATA_WIDTH = 16;
    parameter FRAC_WIDTH = 12;
    parameter ACC_WIDTH  = 40;

    reg clk;
    reg reset;

    reg signed [DATA_WIDTH-1:0] a_real_in;
    reg signed [DATA_WIDTH-1:0] a_imag_in;

    reg signed [DATA_WIDTH-1:0] b_real_in;
    reg signed [DATA_WIDTH-1:0] b_imag_in;

    wire signed [DATA_WIDTH-1:0] a_real_out;
    wire signed [DATA_WIDTH-1:0] a_imag_out;

    wire signed [DATA_WIDTH-1:0] b_real_out;
    wire signed [DATA_WIDTH-1:0] b_imag_out;

    wire signed [ACC_WIDTH-1:0] acc_real_out;
    wire signed [ACC_WIDTH-1:0] acc_imag_out;


    // ====================================================
    // Instantiate Fixed-Point Gauss PE
    // ====================================================

    complex_processing_element_gauss_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) DUT (

        .clk(clk),
        .reset(reset),

        .a_real_in(a_real_in),
        .a_imag_in(a_imag_in),

        .b_real_in(b_real_in),
        .b_imag_in(b_imag_in),

        .a_real_out(a_real_out),
        .a_imag_out(a_imag_out),

        .b_real_out(b_real_out),
        .b_imag_out(b_imag_out),

        .acc_real_out(acc_real_out),
        .acc_imag_out(acc_imag_out)
    );


    // ====================================================
    // Clock generation
    // ====================================================

    initial begin
        clk = 0;

        forever #5 clk = ~clk;
    end


    // ====================================================
    // Test
    // ====================================================

    initial begin

        // ------------------------------------------------
        // Initial state
        // ------------------------------------------------

        reset = 1;

        a_real_in = 0;
        a_imag_in = 0;

        b_real_in = 0;
        b_imag_in = 0;

        // Hold reset for two clock cycles
        #20;

        reset = 0;


        // =================================================
        // TEST 1
        //
        // A = 0.5 + j0.25
        // B = -0.75 + j0.125
        //
        // Expected:
        //
        // C = -0.40625 - j0.125
        //
        // Q4.12:
        //
        // -0.40625 * 4096 = -1664
        // -0.125   * 4096 = -512
        // =================================================

        a_real_in = 2048;
        a_imag_in = 1024;

        b_real_in = -3072;
        b_imag_in = 512;

        // Wait exactly one clock
        #10;

        $display("---------------------------------------------");
        $display("TEST 1");
        $display("---------------------------------------------");

        $display("A = %0d + j%0d",
                 a_real_in,
                 a_imag_in);

        $display("B = %0d + j%0d",
                 b_real_in,
                 b_imag_in);

        $display("Expected real = -1664");
        $display("Expected imag = -512");

        $display("Hardware real = %0d",
                 acc_real_out);

        $display("Hardware imag = %0d",
                 acc_imag_out);


        // =================================================
        // TEST 2
        //
        // A = 0.25 + j0.5
        // B = 0.5 + j0.25
        //
        // Result:
        //
        // C = 0 + j0.3125
        //
        // Q4.12:
        //
        // Real = 0
        // Imag = 1280
        //
        // Accumulated:
        //
        // Real = -1664
        // Imag = -512 + 1280
        //      = 768
        // =================================================

        a_real_in = 1024;
        a_imag_in = 2048;

        b_real_in = 2048;
        b_imag_in = 1024;

        // Wait exactly one clock
        #10;

        $display("---------------------------------------------");
        $display("TEST 2");
        $display("---------------------------------------------");

        $display("Expected accumulated real = -1664");
        $display("Expected accumulated imag = 768");

        $display("Hardware accumulated real = %0d",
                 acc_real_out);

        $display("Hardware accumulated imag = %0d",
                 acc_imag_out);


        // =================================================
        // FINAL CHECK
        // =================================================

        $display("---------------------------------------------");
        $display("FINAL RESULT");
        $display("---------------------------------------------");

        if ((acc_real_out == -1664) &&
            (acc_imag_out == 768)) begin

            $display("RESULT = PASS");

        end
        else begin

            $display("RESULT = FAIL");

        end

        $display("---------------------------------------------");


        // ------------------------------------------------
        // Stop driving inputs so that no additional
        // multiplication occurs.
        // ------------------------------------------------

        a_real_in = 0;
        a_imag_in = 0;

        b_real_in = 0;
        b_imag_in = 0;

        #20;

        $finish;

    end

endmodule