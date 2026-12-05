`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.10.2026 13:40:27
// Design Name: 
// Module Name: tb_complex_processing_element_gauss_pipelined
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

module tb_complex_systolic_array_4x4_gauss_pipelined;

    parameter DATA_WIDTH = 16;
    parameter FRAC_WIDTH = 12;
    parameter ACC_WIDTH  = 40;

    reg clk = 0;
    reg reset = 1;

    reg [4*DATA_WIDTH-1:0] a_real_in;
    reg [4*DATA_WIDTH-1:0] a_imag_in;
    reg [4*DATA_WIDTH-1:0] b_real_in;
    reg [4*DATA_WIDTH-1:0] b_imag_in;

    wire [16*ACC_WIDTH-1:0] acc_real_out;
    wire [16*ACC_WIDTH-1:0] acc_imag_out;

    integer k, lane, idx;
    integer errors;

    reg signed [ACC_WIDTH-1:0] expected_real [0:15];
    reg signed [ACC_WIDTH-1:0] expected_imag [0:15];

    complex_systolic_array_4x4_gauss_pipelined #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) dut (
        .clk(clk),
        .reset(reset),
        .a_real_in(a_real_in),
        .a_imag_in(a_imag_in),
        .b_real_in(b_real_in),
        .b_imag_in(b_imag_in),
        .acc_real_out(acc_real_out),
        .acc_imag_out(acc_imag_out)
    );

    always #5 clk = ~clk;

    task clear_inputs;
        begin
            a_real_in = 0;
            a_imag_in = 0;
            b_real_in = 0;
            b_imag_in = 0;
        end
    endtask

    initial begin
        errors = 0;
        clear_inputs();

        // Expected C = A * B, with:
        // A(i,k) = (k+1) + j(i+1)
        // B(k,j) = (j+1) + j(k+1)
        //
        // Inputs and outputs are Q4.12-scaled integers.

        expected_real[0]  =       0; expected_imag[0]  = 34*4096;
        expected_real[1]  =  10*4096; expected_imag[1] = 38*4096;
        expected_real[2]  =  20*4096; expected_imag[2] = 42*4096;
        expected_real[3]  =  30*4096; expected_imag[3] = 46*4096;

        expected_real[4]  = -10*4096; expected_imag[4] = 38*4096;
        expected_real[5]  =       0; expected_imag[5] = 46*4096;
        expected_real[6]  =  10*4096; expected_imag[6] = 54*4096;
        expected_real[7]  =  20*4096; expected_imag[7] = 62*4096;

        expected_real[8]  = -20*4096; expected_imag[8] = 42*4096;
        expected_real[9]  = -10*4096; expected_imag[9] = 54*4096;
        expected_real[10] =       0; expected_imag[10] = 66*4096;
        expected_real[11] =  10*4096; expected_imag[11] = 78*4096;

        expected_real[12] = -30*4096; expected_imag[12] = 46*4096;
        expected_real[13] = -20*4096; expected_imag[13] = 62*4096;
        expected_real[14] = -10*4096; expected_imag[14] = 78*4096;
        expected_real[15] =       0; expected_imag[15] = 94*4096;

        // Reset the array.
        repeat (3) @(negedge clk);
        reset = 0;

        // Feed k = 0, 1, 2, 3.
        // A input lane i carries A(i,k).
        // B input lane j carries B(k,j).
        for (k = 0; k < 4; k = k + 1) begin
            @(negedge clk);

            for (lane = 0; lane < 4; lane = lane + 1) begin
                // A(lane,k) = (k+1) + j(lane+1)
                a_real_in[lane*DATA_WIDTH +: DATA_WIDTH] =
                    (k+1)*4096;
                a_imag_in[lane*DATA_WIDTH +: DATA_WIDTH] =
                    (lane+1)*4096;

                // B(k,lane) = (lane+1) + j(k+1)
                b_real_in[lane*DATA_WIDTH +: DATA_WIDTH] =
                    (lane+1)*4096;
                b_imag_in[lane*DATA_WIDTH +: DATA_WIDTH] =
                    (k+1)*4096;
            end
        end

        // Stop the input stream after the four matrix terms.
        @(negedge clk);
        clear_inputs();

        // Allow skew registers and all PE pipelines to drain.
        repeat (32) @(negedge clk);

        $display("----------------------------------------");
        $display("Pipelined 4x4 Gauss Array Test");
        $display("----------------------------------------");

        for (idx = 0; idx < 16; idx = idx + 1) begin
            $display(
                "PE[%0d,%0d]: Real=%0d Imag=%0d",
                idx/4, idx%4,
                $signed(acc_real_out[idx*ACC_WIDTH +: ACC_WIDTH]),
                $signed(acc_imag_out[idx*ACC_WIDTH +: ACC_WIDTH])
            );

            if (($signed(acc_real_out[idx*ACC_WIDTH +: ACC_WIDTH])
                    !== expected_real[idx]) ||
                ($signed(acc_imag_out[idx*ACC_WIDTH +: ACC_WIDTH])
                    !== expected_imag[idx])) begin

                errors = errors + 1;

                $display(
                    "  Expected Real=%0d Imag=%0d",
                    expected_real[idx], expected_imag[idx]
                );
            end
        end

        if (errors == 0)
            $display("PASS: All 16 outputs match.");
        else
            $display("FAIL: %0d output(s) mismatch.", errors);

        $display("----------------------------------------");
        $finish;
    end

endmodule

