`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04.10.2026 19:10:43
// Design Name: 
// Module Name: complex_processing_element_gauss_fixed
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

module complex_processing_element_gauss_fixed #(
    parameter DATA_WIDTH = 16,
    parameter FRAC_WIDTH = 12,
    parameter ACC_WIDTH  = 40
)(
    input wire clk,
    input wire reset,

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

    // =========================================================
    // Gauss complex multiplication
    // p1 = ac
    // p2 = bd
    // p3 = (a+b)(c+d)
    //
    // Real = p1 - p2
    // Imag = p3 - p1 - p2
    // =========================================================

    wire signed [DATA_WIDTH:0] a_sum;
    wire signed [DATA_WIDTH:0] b_sum;

    assign a_sum = {a_real_in[DATA_WIDTH-1], a_real_in}
                 + {a_imag_in[DATA_WIDTH-1], a_imag_in};

    assign b_sum = {b_real_in[DATA_WIDTH-1], b_real_in}
                 + {b_imag_in[DATA_WIDTH-1], b_imag_in};

    // Three multiplication operations remain DSP-eligible.
    (* use_dsp = "yes" *)
    wire signed [(2*DATA_WIDTH)-1:0] p1;

    (* use_dsp = "yes" *)
    wire signed [(2*DATA_WIDTH)-1:0] p2;

    (* use_dsp = "yes" *)
    wire signed [(2*DATA_WIDTH)+1:0] p3;

    assign p1 = a_real_in * b_real_in;
    assign p2 = a_imag_in * b_imag_in;
    assign p3 = a_sum * b_sum;

    // Sign-extend products to 34 bits for Q8.24 arithmetic.
    wire signed [(2*DATA_WIDTH)+1:0] p1_ext;
    wire signed [(2*DATA_WIDTH)+1:0] p2_ext;

    assign p1_ext = p1;
    assign p2_ext = p2;

    // Keep addition/subtraction in FPGA fabric if Vivado
    // honors the USE_DSP attribute on these arithmetic nets.
    (* use_dsp = "no" *)
    wire signed [(2*DATA_WIDTH)+1:0] mult_real_raw;

    (* use_dsp = "no" *)
    wire signed [(2*DATA_WIDTH)+1:0] p3_minus_p1;

    (* use_dsp = "no" *)
    wire signed [(2*DATA_WIDTH)+1:0] mult_imag_raw;

    assign mult_real_raw = p1_ext - p2_ext;
    assign p3_minus_p1   = p3 - p1_ext;
    assign mult_imag_raw = p3_minus_p1 - p2_ext;

    // Convert Q8.24 products to Q?.12.
    wire signed [(2*DATA_WIDTH)+1:0] mult_real_scaled;
    wire signed [(2*DATA_WIDTH)+1:0] mult_imag_scaled;

    assign mult_real_scaled = mult_real_raw >>> FRAC_WIDTH;
    assign mult_imag_scaled = mult_imag_raw >>> FRAC_WIDTH;

    // Sign-extend scaled values into the accumulator width.
    wire signed [ACC_WIDTH-1:0] mult_real_acc;
    wire signed [ACC_WIDTH-1:0] mult_imag_acc;

    assign mult_real_acc = mult_real_scaled;
    assign mult_imag_acc = mult_imag_scaled;

    // =========================================================
    // Sequential PE
    // =========================================================

    always @(posedge clk) begin
        if (reset) begin
            a_real_out  <= 0;
            a_imag_out  <= 0;
            b_real_out  <= 0;
            b_imag_out  <= 0;
            acc_real_out <= 0;
            acc_imag_out <= 0;
        end else begin
            acc_real_out <= acc_real_out + mult_real_acc;
            acc_imag_out <= acc_imag_out + mult_imag_acc;

            a_real_out <= a_real_in;
            a_imag_out <= a_imag_in;
            b_real_out <= b_real_in;
            b_imag_out <= b_imag_in;
        end
    end

endmodule

