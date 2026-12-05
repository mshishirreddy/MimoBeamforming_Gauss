`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 17:41:37
// Design Name: 
// Module Name: tb_systolic_array_4x4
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

module tb_systolic_array_4x4;

    reg clk;
    reg reset;

    reg signed [15:0] a0_in;
    reg signed [15:0] a1_in;
    reg signed [15:0] a2_in;
    reg signed [15:0] a3_in;

    reg signed [15:0] b0_in;
    reg signed [15:0] b1_in;
    reg signed [15:0] b2_in;
    reg signed [15:0] b3_in;

    wire signed [31:0] c00, c01, c02, c03;
    wire signed [31:0] c10, c11, c12, c13;
    wire signed [31:0] c20, c21, c22, c23;
    wire signed [31:0] c30, c31, c32, c33;

    systolic_array_4x4 dut (
        .clk(clk),
        .reset(reset),

        .a0_in(a0_in),
        .a1_in(a1_in),
        .a2_in(a2_in),
        .a3_in(a3_in),

        .b0_in(b0_in),
        .b1_in(b1_in),
        .b2_in(b2_in),
        .b3_in(b3_in),

        .c00(c00), .c01(c01), .c02(c02), .c03(c03),
        .c10(c10), .c11(c11), .c12(c12), .c13(c13),
        .c20(c20), .c21(c21), .c22(c22), .c23(c23),
        .c30(c30), .c31(c31), .c32(c32), .c33(c33)
    );

    always #5 clk = ~clk;

    initial begin

        clk = 0;
        reset = 1;

        a0_in = 0;
        a1_in = 0;
        a2_in = 0;
        a3_in = 0;

        b0_in = 0;
        b1_in = 0;
        b2_in = 0;
        b3_in = 0;

        // Reset
        #12;
        reset = 0;

        // Cycle 1
        a0_in = 1;
        a1_in = 0;
        a2_in = 0;
        a3_in = 0;

        b0_in = 17;
        b1_in = 0;
        b2_in = 0;
        b3_in = 0;

        #10;

        // Cycle 2
        a0_in = 2;
        a1_in = 5;
        a2_in = 0;
        a3_in = 0;

        b0_in = 21;
        b1_in = 18;
        b2_in = 0;
        b3_in = 0;

        #10;

        // Cycle 3
        a0_in = 3;
        a1_in = 6;
        a2_in = 9;
        a3_in = 0;

        b0_in = 25;
        b1_in = 22;
        b2_in = 19;
        b3_in = 0;

        #10;

        // Cycle 4
        a0_in = 4;
        a1_in = 7;
        a2_in = 10;
        a3_in = 13;

        b0_in = 29;
        b1_in = 26;
        b2_in = 23;
        b3_in = 20;

        #10;

        // Cycle 5
        a0_in = 0;
        a1_in = 8;
        a2_in = 11;
        a3_in = 14;

        b0_in = 0;
        b1_in = 30;
        b2_in = 27;
        b3_in = 24;

        #10;

        // Cycle 6
        a0_in = 0;
        a1_in = 0;
        a2_in = 12;
        a3_in = 15;

        b0_in = 0;
        b1_in = 0;
        b2_in = 31;
        b3_in = 28;

        #10;

        // Cycle 7
        a0_in = 0;
        a1_in = 0;
        a2_in = 0;
        a3_in = 16;

        b0_in = 0;
        b1_in = 0;
        b2_in = 0;
        b3_in = 32;

        #10;

        // Cycle 8 - flush
        a0_in = 0;
        a1_in = 0;
        a2_in = 0;
        a3_in = 0;

        b0_in = 0;
        b1_in = 0;
        b2_in = 0;
        b3_in = 0;

        #10;
        // Cycle 9 - additional pipeline flush
        a0_in = 0;
        a1_in = 0;
        a2_in = 0;
        a3_in = 0;

        b0_in = 0;
        b1_in = 0;
        b2_in = 0;
        b3_in = 0;

        #10;

        // Cycle 10 - final flush
        a0_in = 0;
        a1_in = 0;
        a2_in = 0;
        a3_in = 0;

        b0_in = 0;
        b1_in = 0;
        b2_in = 0;
        b3_in = 0;

        #10;

        $display("================================");
        $display("4x4 SYSTOLIC ARRAY RESULT");
        $display("================================");

        $display("%d %d %d %d", c00, c01, c02, c03);
        $display("%d %d %d %d", c10, c11, c12, c13);
        $display("%d %d %d %d", c20, c21, c22, c23);
        $display("%d %d %d %d", c30, c31, c32, c33);

        if ((c00 == 250)  && (c01 == 260)  &&
            (c02 == 270)  && (c03 == 280)  &&
            (c10 == 618)  && (c11 == 644)  &&
            (c12 == 670)  && (c13 == 696)  &&
            (c20 == 986)  && (c21 == 1028) &&
            (c22 == 1070) && (c23 == 1112) &&
            (c30 == 1354) && (c31 == 1412) &&
            (c32 == 1470) && (c33 == 1528)) begin

            $display("RESULT = PASS");

        end else begin

            $display("RESULT = FAIL");

        end

        $finish;

    end

endmodule
