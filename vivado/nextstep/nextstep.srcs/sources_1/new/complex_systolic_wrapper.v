`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.10.2026 21:36:46
// Design Name: 
// Module Name: complex_systolic_wrapper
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

module complex_systolic_wrapper #(
    parameter DATA_WIDTH = 16,
    parameter FRAC_WIDTH = 12,
    parameter ACC_WIDTH  = 40
)(
    input wire clk,
    input wire reset,

    // One complex A input stream
    input wire signed [DATA_WIDTH-1:0] a_real_in,
    input wire signed [DATA_WIDTH-1:0] a_imag_in,

    // One complex B input stream
    input wire signed [DATA_WIDTH-1:0] b_real_in,
    input wire signed [DATA_WIDTH-1:0] b_imag_in,

    // Load input sample
    input wire input_valid,

    // Start matrix multiplication
    input wire start,

    // Result outputs
    output reg signed [ACC_WIDTH-1:0] result_real,
    output reg signed [ACC_WIDTH-1:0] result_imag,

    output reg result_valid,
    output reg done
);

    // ============================================================
    // Internal streams to the 4x4 systolic array
    // ============================================================

    reg signed [DATA_WIDTH-1:0] a0_real;
    reg signed [DATA_WIDTH-1:0] a0_imag;

    reg signed [DATA_WIDTH-1:0] a1_real;
    reg signed [DATA_WIDTH-1:0] a1_imag;

    reg signed [DATA_WIDTH-1:0] a2_real;
    reg signed [DATA_WIDTH-1:0] a2_imag;

    reg signed [DATA_WIDTH-1:0] a3_real;
    reg signed [DATA_WIDTH-1:0] a3_imag;

    reg signed [DATA_WIDTH-1:0] b0_real;
    reg signed [DATA_WIDTH-1:0] b0_imag;

    reg signed [DATA_WIDTH-1:0] b1_real;
    reg signed [DATA_WIDTH-1:0] b1_imag;

    reg signed [DATA_WIDTH-1:0] b2_real;
    reg signed [DATA_WIDTH-1:0] b2_imag;

    reg signed [DATA_WIDTH-1:0] b3_real;
    reg signed [DATA_WIDTH-1:0] b3_imag;


    // ============================================================
    // Systolic array outputs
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
    // 4x4 fixed-point Gauss systolic array
    // ============================================================

    complex_systolic_array_4x4_fixed #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(FRAC_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) accelerator (
        .clk(clk),
        .reset(reset),

        .a0_real_in(a0_real),
        .a0_imag_in(a0_imag),

        .a1_real_in(a1_real),
        .a1_imag_in(a1_imag),

        .a2_real_in(a2_real),
        .a2_imag_in(a2_imag),

        .a3_real_in(a3_real),
        .a3_imag_in(a3_imag),

        .b0_real_in(b0_real),
        .b0_imag_in(b0_imag),

        .b1_real_in(b1_real),
        .b1_imag_in(b1_imag),

        .b2_real_in(b2_real),
        .b2_imag_in(b2_imag),

        .b3_real_in(b3_real),
        .b3_imag_in(b3_imag),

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
    // Simple control logic
    //
    // This wrapper is primarily being used to give the accelerator
    // a practical top-level interface for synthesis/implementation.
    // ============================================================

    reg [4:0] cycle_count;

    always @(posedge clk) begin

        if (reset) begin

            a0_real <= 0;
            a0_imag <= 0;
            a1_real <= 0;
            a1_imag <= 0;
            a2_real <= 0;
            a2_imag <= 0;
            a3_real <= 0;
            a3_imag <= 0;

            b0_real <= 0;
            b0_imag <= 0;
            b1_real <= 0;
            b1_imag <= 0;
            b2_real <= 0;
            b2_imag <= 0;
            b3_real <= 0;
            b3_imag <= 0;

            cycle_count <= 0;

            result_real <= 0;
            result_imag <= 0;

            result_valid <= 0;
            done <= 0;

        end else begin

            result_valid <= 0;
            done <= 0;

            // ----------------------------------------------------
            // For the implementation benchmark we keep the
            // accelerator active and provide the input streams
            // through the wrapper.
            // ----------------------------------------------------

            if (input_valid) begin

                a0_real <= a_real_in;
                a0_imag <= a_imag_in;

                b0_real <= b_real_in;
                b0_imag <= b_imag_in;

            end

            // ----------------------------------------------------
            // Start resets the wrapper's cycle counter.
            // ----------------------------------------------------

            if (start) begin
                cycle_count <= 0;
            end else begin

                if (cycle_count < 31)
                    cycle_count <= cycle_count + 1;

            end

            // ----------------------------------------------------
            // Expose one accelerator result for observation.
            // ----------------------------------------------------

            if (cycle_count == 20) begin

                result_real <= c00_real;
                result_imag <= c00_imag;

                result_valid <= 1;
                done <= 1;

            end

        end
    end

endmodule
