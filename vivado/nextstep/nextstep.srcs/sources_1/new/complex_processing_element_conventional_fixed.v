`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.10.2026 22:03:26
// Design Name: 
// Module Name: complex_processing_element_conventional_fixed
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

module complex_processing_element_conventional_fixed #(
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

    // ============================================================
    // Four real multiplications
    //
    // (a + jb)(c + jd)
    //
    // Real = ac - bd
    // Imag = ad + bc
    // ============================================================

    wire signed [(2*DATA_WIDTH)-1:0] ac;
    wire signed [(2*DATA_WIDTH)-1:0] bd;
    wire signed [(2*DATA_WIDTH)-1:0] ad;
    wire signed [(2*DATA_WIDTH)-1:0] bc;

    assign ac = a_real_in * b_real_in;
    assign bd = a_imag_in * b_imag_in;

    assign ad = a_real_in * b_imag_in;
    assign bc = a_imag_in * b_real_in;


    // ============================================================
    // Extend products before addition/subtraction
    // ============================================================

    wire signed [(2*DATA_WIDTH):0] ac_ext;
    wire signed [(2*DATA_WIDTH):0] bd_ext;
    wire signed [(2*DATA_WIDTH):0] ad_ext;
    wire signed [(2*DATA_WIDTH):0] bc_ext;

    assign ac_ext = ac;
    assign bd_ext = bd;
    assign ad_ext = ad;
    assign bc_ext = bc;


    // ============================================================
    // Raw complex multiplication result
    // ============================================================

    wire signed [(2*DATA_WIDTH):0] real_raw;
    wire signed [(2*DATA_WIDTH):0] imag_raw;

    assign real_raw = ac_ext - bd_ext;
    assign imag_raw = ad_ext + bc_ext;


    // ============================================================
    // Convert Q8.24 product back to Q4.12
    // ============================================================

    wire signed [(2*DATA_WIDTH):0] real_scaled;
    wire signed [(2*DATA_WIDTH):0] imag_scaled;

    assign real_scaled = real_raw >>> FRAC_WIDTH;
    assign imag_scaled = imag_raw >>> FRAC_WIDTH;


    // ============================================================
    // Accumulator width conversion
    // ============================================================

    wire signed [ACC_WIDTH-1:0] real_acc;
    wire signed [ACC_WIDTH-1:0] imag_acc;

    assign real_acc = real_scaled;
    assign imag_acc = imag_scaled;


    // ============================================================
    // Clocked accumulation and systolic forwarding
    // ============================================================

    always @(posedge clk) begin

        if (reset) begin

            a_real_out <= 0;
            a_imag_out <= 0;

            b_real_out <= 0;
            b_imag_out <= 0;

            acc_real_out <= 0;
            acc_imag_out <= 0;

        end

        else begin

            // Accumulate complex product
            acc_real_out <= acc_real_out + real_acc;
            acc_imag_out <= acc_imag_out + imag_acc;

            // Forward A to the right
            a_real_out <= a_real_in;
            a_imag_out <= a_imag_in;

            // Forward B downward
            b_real_out <= b_real_in;
            b_imag_out <= b_imag_in;

        end

    end

endmodule
