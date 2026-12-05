`timescale 1ns / 1ps
module complex_systolic_array_4x4_conventional_scheduled #(
    parameter DATA_WIDTH = 16,
    parameter FRAC_WIDTH = 12,
    parameter ACC_WIDTH = 40
)(
    input wire clk,
    input wire reset,
    input wire feed_valid,
    input wire [4*DATA_WIDTH-1:0] a_real,
    input wire [4*DATA_WIDTH-1:0] a_imag,
    input wire [4*DATA_WIDTH-1:0] b_real,
    input wire [4*DATA_WIDTH-1:0] b_imag,
    output wire [16*ACC_WIDTH-1:0] c_real,
    output wire [16*ACC_WIDTH-1:0] c_imag
);
    wire [3:0] av;
    wire [3:0] bv;
    assign av[0] = feed_valid;
    assign bv[0] = feed_valid;
    reg [0:0] av_pipe_1;
    reg [0:0] bv_pipe_1;
    always @(posedge clk) begin
        if (reset) begin av_pipe_1 <= 0; bv_pipe_1 <= 0; end
        else begin
            av_pipe_1 <= feed_valid; bv_pipe_1 <= feed_valid;
        end
    end
    assign av[1] = av_pipe_1[0];
    assign bv[1] = bv_pipe_1[0];
    reg [1:0] av_pipe_2;
    reg [1:0] bv_pipe_2;
    always @(posedge clk) begin
        if (reset) begin av_pipe_2 <= 0; bv_pipe_2 <= 0; end
        else begin
            av_pipe_2 <= {av_pipe_2[0:0], feed_valid}; bv_pipe_2 <= {bv_pipe_2[0:0], feed_valid};
        end
    end
    assign av[2] = av_pipe_2[1];
    assign bv[2] = bv_pipe_2[1];
    reg [2:0] av_pipe_3;
    reg [2:0] bv_pipe_3;
    always @(posedge clk) begin
        if (reset) begin av_pipe_3 <= 0; bv_pipe_3 <= 0; end
        else begin
            av_pipe_3 <= {av_pipe_3[1:0], feed_valid}; bv_pipe_3 <= {bv_pipe_3[1:0], feed_valid};
        end
    end
    assign av[3] = av_pipe_3[2];
    assign bv[3] = bv_pipe_3[2];
    wire signed [DATA_WIDTH-1:0] ar [0:3];
    wire signed [DATA_WIDTH-1:0] ai [0:3];
    wire signed [DATA_WIDTH-1:0] br [0:3];
    wire signed [DATA_WIDTH-1:0] bi [0:3];
    wire signed [ACC_WIDTH-1:0] cr [0:3][0:3];
    wire signed [ACC_WIDTH-1:0] ci [0:3][0:3];

    assign ar[0] = feed_valid ? $signed(a_real[0*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
    assign ai[0] = feed_valid ? $signed(a_imag[0*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
    reg signed [DATA_WIDTH-1:0] ar_pipe_1 [0:0];
    reg signed [DATA_WIDTH-1:0] ai_pipe_1 [0:0];
    integer ka1;
    always @(posedge clk) begin
        if (reset) begin
            for (ka1=0; ka1<1; ka1=ka1+1) begin ar_pipe_1[ka1]<=0; ai_pipe_1[ka1]<=0; end
        end else begin
            ar_pipe_1[0] <= feed_valid ? $signed(a_real[1*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            ai_pipe_1[0] <= feed_valid ? $signed(a_imag[1*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            for (ka1=1; ka1<1; ka1=ka1+1) begin ar_pipe_1[ka1]<=ar_pipe_1[ka1-1]; ai_pipe_1[ka1]<=ai_pipe_1[ka1-1]; end
        end
    end
    assign ar[1] = ar_pipe_1[0];
    assign ai[1] = ai_pipe_1[0];
    reg signed [DATA_WIDTH-1:0] ar_pipe_2 [0:1];
    reg signed [DATA_WIDTH-1:0] ai_pipe_2 [0:1];
    integer ka2;
    always @(posedge clk) begin
        if (reset) begin
            for (ka2=0; ka2<2; ka2=ka2+1) begin ar_pipe_2[ka2]<=0; ai_pipe_2[ka2]<=0; end
        end else begin
            ar_pipe_2[0] <= feed_valid ? $signed(a_real[2*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            ai_pipe_2[0] <= feed_valid ? $signed(a_imag[2*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            for (ka2=1; ka2<2; ka2=ka2+1) begin ar_pipe_2[ka2]<=ar_pipe_2[ka2-1]; ai_pipe_2[ka2]<=ai_pipe_2[ka2-1]; end
        end
    end
    assign ar[2] = ar_pipe_2[1];
    assign ai[2] = ai_pipe_2[1];
    reg signed [DATA_WIDTH-1:0] ar_pipe_3 [0:2];
    reg signed [DATA_WIDTH-1:0] ai_pipe_3 [0:2];
    integer ka3;
    always @(posedge clk) begin
        if (reset) begin
            for (ka3=0; ka3<3; ka3=ka3+1) begin ar_pipe_3[ka3]<=0; ai_pipe_3[ka3]<=0; end
        end else begin
            ar_pipe_3[0] <= feed_valid ? $signed(a_real[3*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            ai_pipe_3[0] <= feed_valid ? $signed(a_imag[3*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            for (ka3=1; ka3<3; ka3=ka3+1) begin ar_pipe_3[ka3]<=ar_pipe_3[ka3-1]; ai_pipe_3[ka3]<=ai_pipe_3[ka3-1]; end
        end
    end
    assign ar[3] = ar_pipe_3[2];
    assign ai[3] = ai_pipe_3[2];
    assign br[0] = feed_valid ? $signed(b_real[0*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
    assign bi[0] = feed_valid ? $signed(b_imag[0*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
    reg signed [DATA_WIDTH-1:0] br_pipe_1 [0:0];
    reg signed [DATA_WIDTH-1:0] bi_pipe_1 [0:0];
    integer kb1;
    always @(posedge clk) begin
        if (reset) begin
            for (kb1=0; kb1<1; kb1=kb1+1) begin br_pipe_1[kb1]<=0; bi_pipe_1[kb1]<=0; end
        end else begin
            br_pipe_1[0] <= feed_valid ? $signed(b_real[1*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            bi_pipe_1[0] <= feed_valid ? $signed(b_imag[1*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            for (kb1=1; kb1<1; kb1=kb1+1) begin br_pipe_1[kb1]<=br_pipe_1[kb1-1]; bi_pipe_1[kb1]<=bi_pipe_1[kb1-1]; end
        end
    end
    assign br[1] = br_pipe_1[0];
    assign bi[1] = bi_pipe_1[0];
    reg signed [DATA_WIDTH-1:0] br_pipe_2 [0:1];
    reg signed [DATA_WIDTH-1:0] bi_pipe_2 [0:1];
    integer kb2;
    always @(posedge clk) begin
        if (reset) begin
            for (kb2=0; kb2<2; kb2=kb2+1) begin br_pipe_2[kb2]<=0; bi_pipe_2[kb2]<=0; end
        end else begin
            br_pipe_2[0] <= feed_valid ? $signed(b_real[2*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            bi_pipe_2[0] <= feed_valid ? $signed(b_imag[2*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            for (kb2=1; kb2<2; kb2=kb2+1) begin br_pipe_2[kb2]<=br_pipe_2[kb2-1]; bi_pipe_2[kb2]<=bi_pipe_2[kb2-1]; end
        end
    end
    assign br[2] = br_pipe_2[1];
    assign bi[2] = bi_pipe_2[1];
    reg signed [DATA_WIDTH-1:0] br_pipe_3 [0:2];
    reg signed [DATA_WIDTH-1:0] bi_pipe_3 [0:2];
    integer kb3;
    always @(posedge clk) begin
        if (reset) begin
            for (kb3=0; kb3<3; kb3=kb3+1) begin br_pipe_3[kb3]<=0; bi_pipe_3[kb3]<=0; end
        end else begin
            br_pipe_3[0] <= feed_valid ? $signed(b_real[3*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            bi_pipe_3[0] <= feed_valid ? $signed(b_imag[3*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};
            for (kb3=1; kb3<3; kb3=kb3+1) begin br_pipe_3[kb3]<=br_pipe_3[kb3-1]; bi_pipe_3[kb3]<=bi_pipe_3[kb3-1]; end
        end
    end
    assign br[3] = br_pipe_3[2];
    assign bi[3] = bi_pipe_3[2];

    complex_systolic_array_4x4_conventional_fixed #(
        .DATA_WIDTH(DATA_WIDTH), .FRAC_WIDTH(FRAC_WIDTH), .ACC_WIDTH(ACC_WIDTH)
    ) array (
        .clk(clk), .reset(reset),
        .a_valid_in(av), .b_valid_in(bv),
        .a0_real_in(ar[0]), .a0_imag_in(ai[0]),
        .a1_real_in(ar[1]), .a1_imag_in(ai[1]),
        .a2_real_in(ar[2]), .a2_imag_in(ai[2]),
        .a3_real_in(ar[3]), .a3_imag_in(ai[3]),
        .b0_real_in(br[0]), .b0_imag_in(bi[0]),
        .b1_real_in(br[1]), .b1_imag_in(bi[1]),
        .b2_real_in(br[2]), .b2_imag_in(bi[2]),
        .b3_real_in(br[3]), .b3_imag_in(bi[3]),
        .c00_real(cr[0][0]), .c00_imag(ci[0][0]),
        .c01_real(cr[0][1]), .c01_imag(ci[0][1]),
        .c02_real(cr[0][2]), .c02_imag(ci[0][2]),
        .c03_real(cr[0][3]), .c03_imag(ci[0][3]),
        .c10_real(cr[1][0]), .c10_imag(ci[1][0]),
        .c11_real(cr[1][1]), .c11_imag(ci[1][1]),
        .c12_real(cr[1][2]), .c12_imag(ci[1][2]),
        .c13_real(cr[1][3]), .c13_imag(ci[1][3]),
        .c20_real(cr[2][0]), .c20_imag(ci[2][0]),
        .c21_real(cr[2][1]), .c21_imag(ci[2][1]),
        .c22_real(cr[2][2]), .c22_imag(ci[2][2]),
        .c23_real(cr[2][3]), .c23_imag(ci[2][3]),
        .c30_real(cr[3][0]), .c30_imag(ci[3][0]),
        .c31_real(cr[3][1]), .c31_imag(ci[3][1]),
        .c32_real(cr[3][2]), .c32_imag(ci[3][2]),
        .c33_real(cr[3][3]), .c33_imag(ci[3][3])
    );

    assign c_real[0*ACC_WIDTH +: ACC_WIDTH] = cr[0][0];
    assign c_imag[0*ACC_WIDTH +: ACC_WIDTH] = ci[0][0];
    assign c_real[1*ACC_WIDTH +: ACC_WIDTH] = cr[0][1];
    assign c_imag[1*ACC_WIDTH +: ACC_WIDTH] = ci[0][1];
    assign c_real[2*ACC_WIDTH +: ACC_WIDTH] = cr[0][2];
    assign c_imag[2*ACC_WIDTH +: ACC_WIDTH] = ci[0][2];
    assign c_real[3*ACC_WIDTH +: ACC_WIDTH] = cr[0][3];
    assign c_imag[3*ACC_WIDTH +: ACC_WIDTH] = ci[0][3];
    assign c_real[4*ACC_WIDTH +: ACC_WIDTH] = cr[1][0];
    assign c_imag[4*ACC_WIDTH +: ACC_WIDTH] = ci[1][0];
    assign c_real[5*ACC_WIDTH +: ACC_WIDTH] = cr[1][1];
    assign c_imag[5*ACC_WIDTH +: ACC_WIDTH] = ci[1][1];
    assign c_real[6*ACC_WIDTH +: ACC_WIDTH] = cr[1][2];
    assign c_imag[6*ACC_WIDTH +: ACC_WIDTH] = ci[1][2];
    assign c_real[7*ACC_WIDTH +: ACC_WIDTH] = cr[1][3];
    assign c_imag[7*ACC_WIDTH +: ACC_WIDTH] = ci[1][3];
    assign c_real[8*ACC_WIDTH +: ACC_WIDTH] = cr[2][0];
    assign c_imag[8*ACC_WIDTH +: ACC_WIDTH] = ci[2][0];
    assign c_real[9*ACC_WIDTH +: ACC_WIDTH] = cr[2][1];
    assign c_imag[9*ACC_WIDTH +: ACC_WIDTH] = ci[2][1];
    assign c_real[10*ACC_WIDTH +: ACC_WIDTH] = cr[2][2];
    assign c_imag[10*ACC_WIDTH +: ACC_WIDTH] = ci[2][2];
    assign c_real[11*ACC_WIDTH +: ACC_WIDTH] = cr[2][3];
    assign c_imag[11*ACC_WIDTH +: ACC_WIDTH] = ci[2][3];
    assign c_real[12*ACC_WIDTH +: ACC_WIDTH] = cr[3][0];
    assign c_imag[12*ACC_WIDTH +: ACC_WIDTH] = ci[3][0];
    assign c_real[13*ACC_WIDTH +: ACC_WIDTH] = cr[3][1];
    assign c_imag[13*ACC_WIDTH +: ACC_WIDTH] = ci[3][1];
    assign c_real[14*ACC_WIDTH +: ACC_WIDTH] = cr[3][2];
    assign c_imag[14*ACC_WIDTH +: ACC_WIDTH] = ci[3][2];
    assign c_real[15*ACC_WIDTH +: ACC_WIDTH] = cr[3][3];
    assign c_imag[15*ACC_WIDTH +: ACC_WIDTH] = ci[3][3];
endmodule
