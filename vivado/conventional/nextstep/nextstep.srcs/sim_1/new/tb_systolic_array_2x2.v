`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 17:15:16
// Design Name: 
// Module Name: tb_systolic_array_2x2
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

module tb_systolic_array_2x2;

    reg clk;
    reg reset;

    reg signed [15:0] a0_in;
    reg signed [15:0] a1_in;
    reg signed [15:0] b0_in;
    reg signed [15:0] b1_in;

    wire signed [31:0] c00;
    wire signed [31:0] c01;
    wire signed [31:0] c10;
    wire signed [31:0] c11;

    systolic_array_2x2 dut (
        .clk(clk),
        .reset(reset),

        .a0_in(a0_in),
        .a1_in(a1_in),

        .b0_in(b0_in),
        .b1_in(b1_in),

        .c00(c00),
        .c01(c01),
        .c10(c10),
        .c11(c11)
    );

    // 10 ns clock
    always #5 clk = ~clk;

    initial begin

        clk = 0;
        reset = 1;

        a0_in = 0;
        a1_in = 0;
        b0_in = 0;
        b1_in = 0;

        // Reset
        #12;
        reset = 0;

        // --------------------------------
        // Cycle 1
        // A11 = 1, B11 = 5
        // --------------------------------
        a0_in = 1;
        a1_in = 0;
        b0_in = 5;
        b1_in = 0;

        #10;

        // --------------------------------
        // Cycle 2
        // A12 = 2, A21 = 3
        // B21 = 7, B12 = 6
        // --------------------------------
        a0_in = 2;
        a1_in = 3;
        b0_in = 7;
        b1_in = 6;

        #10;

        // --------------------------------
        // Cycle 3
        // A22 = 4, B22 = 8
        // --------------------------------
        a0_in = 0;
        a1_in = 4;
        b0_in = 0;
        b1_in = 8;

        #10;

        // --------------------------------
        // Cycle 4
        // Flush pipeline
        // --------------------------------
        a0_in = 0;
        a1_in = 0;
        b0_in = 0;
        b1_in = 0;

        #10;

        // --------------------------------
        // Check result
        // --------------------------------

        $display("--------------------------------");
        $display("C11 = %d", c00);
        $display("C12 = %d", c01);
        $display("C21 = %d", c10);
        $display("C22 = %d", c11);
        $display("--------------------------------");

        if ((c00 == 19) &&
            (c01 == 22) &&
            (c10 == 43) &&
            (c11 == 50)) begin

            $display("RESULT = PASS");

        end else begin

            $display("RESULT = FAIL");

        end

        $finish;

    end

endmodule