`timescale 1ns / 1ps

module complex_processing_element_conventional_fixed #(
    parameter DATA_WIDTH = 16,
    parameter FRAC_WIDTH = 12,
    parameter ACC_WIDTH  = 40
)(
    input wire clk,
    input wire reset,
    input wire a_valid_in,
    output reg a_valid_out,
    input wire b_valid_in,
    output reg b_valid_out,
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
    // Full-precision 16x16 products and 33-bit complex recombination.
    wire signed [(2*DATA_WIDTH)-1:0] ac = a_real_in * b_real_in;
    wire signed [(2*DATA_WIDTH)-1:0] bd = a_imag_in * b_imag_in;
    wire signed [(2*DATA_WIDTH)-1:0] ad = a_real_in * b_imag_in;
    wire signed [(2*DATA_WIDTH)-1:0] bc = a_imag_in * b_real_in;

    wire signed [(2*DATA_WIDTH):0] ac_ext = ac;
    wire signed [(2*DATA_WIDTH):0] bd_ext = bd;
    wire signed [(2*DATA_WIDTH):0] ad_ext = ad;
    wire signed [(2*DATA_WIDTH):0] bc_ext = bc;
    wire signed [(2*DATA_WIDTH):0] real_raw = ac_ext - bd_ext;
    wire signed [(2*DATA_WIDTH):0] imag_raw = ad_ext + bc_ext;

    // Preserve arithmetic-shift truncation from Q8.24 to Q4.12, then
    // sign-extend to the 40-bit accumulator before registering the term.
    wire signed [(2*DATA_WIDTH):0] real_scaled = real_raw >>> FRAC_WIDTH;
    wire signed [(2*DATA_WIDTH):0] imag_scaled = imag_raw >>> FRAC_WIDTH;
    wire signed [ACC_WIDTH-1:0] real_acc = real_scaled;
    wire signed [ACC_WIDTH-1:0] imag_acc = imag_scaled;

    reg signed [ACC_WIDTH-1:0] real_term_reg;
    reg signed [ACC_WIDTH-1:0] imag_term_reg;
    reg term_valid_reg;

    always @(posedge clk) begin
        if (reset) begin
            a_real_out <= 0;
            a_imag_out <= 0;
            b_real_out <= 0;
            b_imag_out <= 0;
            a_valid_out <= 1'b0;
            b_valid_out <= 1'b0;
            real_term_reg <= 0;
            imag_term_reg <= 0;
            term_valid_reg <= 1'b0;
            acc_real_out <= 0;
            acc_imag_out <= 0;
        end else begin
            // Systolic operand and validity forwarding remains one cycle.
            a_real_out <= a_real_in;
            a_imag_out <= a_imag_in;
            b_real_out <= b_real_in;
            b_imag_out <= b_imag_in;
            a_valid_out <= a_valid_in;
            b_valid_out <= b_valid_in;

            // Register the exact scaled term between DSP arithmetic and
            // the 40-bit feedback adder. The delayed valid bit qualifies
            // that term exactly once on the following edge.
            real_term_reg <= real_acc;
            imag_term_reg <= imag_acc;
            term_valid_reg <= a_valid_in && b_valid_in;
            if (term_valid_reg) begin
                acc_real_out <= acc_real_out + real_term_reg;
                acc_imag_out <= acc_imag_out + imag_term_reg;
            end
        end
    end
endmodule
