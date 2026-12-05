`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 14:47:20
// Design Name: 
// Module Name: tb_processing_element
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

module tb_processing_element;

    reg clk;
    reg reset;

    reg signed [15:0] a_in;
    reg signed [15:0] b_in;

    wire signed [15:0] a_out;
    wire signed [15:0] b_out;

    wire signed [31:0] acc_out;

    processing_element uut (
        .clk(clk),
        .reset(reset),

        .a_in(a_in),
        .b_in(b_in),

        .a_out(a_out),
        .b_out(b_out),

        .acc_out(acc_out)
    );

    // Clock: 10 ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin

        // Initial values
        reset = 1;
        a_in = 0;
        b_in = 0;

        // Hold reset for one clock
        #10;

        reset = 0;

        // Clock 1: 2 × 3
        a_in = 2;
        b_in = 3;

        #10;

        // Clock 2: 4 × 5
        a_in = 4;
        b_in = 5;

        #10;

        // Clock 3: 1 × 7
        a_in = 1;
        b_in = 7;

        #10;

        // Display final result
        $display("Final accumulator = %d", acc_out);

        if (acc_out == 33)
            $display("RESULT: PASS");
        else
            $display("RESULT: FAIL");

        #10;
        $finish;

    end

endmodule
