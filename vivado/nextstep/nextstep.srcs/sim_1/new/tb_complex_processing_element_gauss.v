`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 18:20:59
// Design Name: 
// Module Name: tb_complex_processing_element_gauss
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

module tb_complex_processing_element_gauss;

    reg clk;
    reg reset;

    reg signed [15:0] a_real_in;
    reg signed [15:0] a_imag_in;

    reg signed [15:0] b_real_in;
    reg signed [15:0] b_imag_in;

    wire signed [15:0] a_real_out;
    wire signed [15:0] a_imag_out;

    wire signed [15:0] b_real_out;
    wire signed [15:0] b_imag_out;

    wire signed [31:0] acc_real_out;
    wire signed [31:0] acc_imag_out;


    complex_processing_element_gauss dut (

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


    // 10 ns clock
    always #5 clk = ~clk;


    initial begin

        clk = 0;
        reset = 1;

        a_real_in = 0;
        a_imag_in = 0;

        b_real_in = 0;
        b_imag_in = 0;


        // Reset
        #12;
        reset = 0;


        // =====================================================
        // Test 1
        //
        // (2 + j3)(4 + j5)
        // = -7 + j22
        // =====================================================

        a_real_in = 2;
        a_imag_in = 3;

        b_real_in = 4;
        b_imag_in = 5;

        #10;


        $display("--------------------------------");
        $display("TEST 1");
        $display("Real = %d", acc_real_out);
        $display("Imag = %d", acc_imag_out);


        // =====================================================
        // Test 2
        //
        // (1 + j2)(3 + j4)
        // = -5 + j10
        //
        // Since the PE accumulates:
        //
        // Real = -7 + (-5) = -12
        // Imag = 22 + 10 = 32
        // =====================================================

        a_real_in = 1;
        a_imag_in = 2;

        b_real_in = 3;
        b_imag_in = 4;

        #10;


        $display("--------------------------------");
        $display("TEST 2 - ACCUMULATED");
        $display("Real = %d", acc_real_out);
        $display("Imag = %d", acc_imag_out);


        // =====================================================
        // Check result
        // =====================================================

        if ((acc_real_out == -12) &&
            (acc_imag_out == 32)) begin

            $display("RESULT = PASS");

        end else begin

            $display("RESULT = FAIL");

        end


        $finish;

    end

endmodule


