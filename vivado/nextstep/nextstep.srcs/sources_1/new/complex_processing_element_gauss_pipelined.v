`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.10.2026 13:38:02
// Design Name: 
// Module Name: complex_processing_element_gauss_pipelined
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

module complex_processing_element_gauss_pipelined #(
    parameter DATA_WIDTH = 16,
    parameter FRAC_WIDTH = 12,
    parameter ACC_WIDTH  = 40
)(
    input wire clk,
    input wire reset,
    input wire accumulate_enable,

    input wire signed [DATA_WIDTH-1:0] a_real_in,
    input wire signed [DATA_WIDTH-1:0] a_imag_in,
    input wire signed [DATA_WIDTH-1:0] b_real_in,
    input wire signed [DATA_WIDTH-1:0] b_imag_in,

    output reg signed [DATA_WIDTH-1:0] a_real_out,
    output reg signed [DATA_WIDTH-1:0] a_imag_out,
    output reg signed [DATA_WIDTH-1:0] b_real_out,
    output reg signed [DATA_WIDTH-1:0] b_imag_out,

    output reg signed [ACC_WIDTH-1:0] acc_real_out,
    output reg signed [ACC_WIDTH-1:0] acc_imag_out
);

    // Stage 1: three Gauss multiplications.
    wire signed [DATA_WIDTH:0] a_sum =
        {a_real_in[DATA_WIDTH-1], a_real_in} +
        {a_imag_in[DATA_WIDTH-1], a_imag_in};

    wire signed [DATA_WIDTH:0] b_sum =
        {b_real_in[DATA_WIDTH-1], b_real_in} +
        {b_imag_in[DATA_WIDTH-1], b_imag_in};

    (* use_dsp = "yes" *)
    wire signed [2*DATA_WIDTH-1:0] p1 =
        a_real_in * b_real_in;

    (* use_dsp = "yes" *)
    wire signed [2*DATA_WIDTH-1:0] p2 =
        a_imag_in * b_imag_in;

    (* use_dsp = "yes" *)
    wire signed [2*DATA_WIDTH+1:0] p3 =
        a_sum * b_sum;

    reg signed [2*DATA_WIDTH-1:0] p1_reg, p2_reg;
    reg signed [2*DATA_WIDTH+1:0] p3_reg;

    // Two-cycle valid pipeline.
    reg valid_s1, valid_s2;

    // Stage 2: complex arithmetic and fixed-point scaling.
    wire signed [2*DATA_WIDTH+1:0] p1_ext = p1_reg;
    wire signed [2*DATA_WIDTH+1:0] p2_ext = p2_reg;

    (* use_dsp = "no" *)
    wire signed [2*DATA_WIDTH+1:0] real_raw =
        p1_ext - p2_ext;

    (* use_dsp = "no" *)
    wire signed [2*DATA_WIDTH+1:0] imag_raw =
        (p3_reg - p1_ext) - p2_ext;

    wire signed [2*DATA_WIDTH+1:0] real_scaled =
        real_raw >>> FRAC_WIDTH;

    wire signed [2*DATA_WIDTH+1:0] imag_scaled =
        imag_raw >>> FRAC_WIDTH;

    reg signed [ACC_WIDTH-1:0] real_product_s2;
    reg signed [ACC_WIDTH-1:0] imag_product_s2;

    // Preserve the two-cycle operand-forwarding interface.
    reg signed [DATA_WIDTH-1:0] ar_s1, ai_s1, br_s1, bi_s1;
    reg signed [DATA_WIDTH-1:0] ar_s2, ai_s2, br_s2, bi_s2;

    always @(posedge clk) begin
        if (reset) begin
            p1_reg <= 0;
            p2_reg <= 0;
            p3_reg <= 0;

            real_product_s2 <= 0;
            imag_product_s2 <= 0;

            valid_s1 <= 0;
            valid_s2 <= 0;

            ar_s1 <= 0; ai_s1 <= 0;
            br_s1 <= 0; bi_s1 <= 0;
            ar_s2 <= 0; ai_s2 <= 0;
            br_s2 <= 0; bi_s2 <= 0;

            a_real_out <= 0;
            a_imag_out <= 0;
            b_real_out <= 0;
            b_imag_out <= 0;

            acc_real_out <= 0;
            acc_imag_out <= 0;
        end else begin
            // Stage 1: register products and valid.
            p1_reg <= p1;
            p2_reg <= p2;
            p3_reg <= p3;
            valid_s1 <= accumulate_enable;

            ar_s1 <= a_real_in;
            ai_s1 <= a_imag_in;
            br_s1 <= b_real_in;
            bi_s1 <= b_imag_in;

            // Stage 2: register the scaled product.
            real_product_s2 <= real_scaled;
            imag_product_s2 <= imag_scaled;
            valid_s2 <= valid_s1;

            ar_s2 <= ar_s1;
            ai_s2 <= ai_s1;
            br_s2 <= br_s1;
            bi_s2 <= bi_s1;

            // Forward operands after two cycles.
            a_real_out <= ar_s2;
            a_imag_out <= ai_s2;
            b_real_out <= br_s2;
            b_imag_out <= bi_s2;

            // Accumulate only products marked valid.
            if (valid_s2) begin
                acc_real_out <= acc_real_out + real_product_s2;
                acc_imag_out <= acc_imag_out + imag_product_s2;
            end
        end
    end

endmodule
