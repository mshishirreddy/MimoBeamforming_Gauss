`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.10.2026 13:44:11
// Design Name: 
// Module Name: complex_systolic_array_4x4_gauss_pipelined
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

module complex_systolic_array_4x4_gauss_pipelined #(
    parameter DATA_WIDTH = 16,
    parameter FRAC_WIDTH = 12,
    parameter ACC_WIDTH  = 40
)(
    input wire clk,
    input wire reset,
    input wire accumulate_enable,

    input wire [4*DATA_WIDTH-1:0] a_real,
    input wire [4*DATA_WIDTH-1:0] a_imag,
    input wire [4*DATA_WIDTH-1:0] b_real,
    input wire [4*DATA_WIDTH-1:0] b_imag,

    output wire [16*ACC_WIDTH-1:0] c_real,
    output wire [16*ACC_WIDTH-1:0] c_imag
);

    localparam integer HOP_LATENCY = 3;

    wire signed [DATA_WIDTH-1:0] ar [0:3][0:3];
    wire signed [DATA_WIDTH-1:0] ai [0:3][0:3];
    wire signed [DATA_WIDTH-1:0] br [0:3][0:3];
    wire signed [DATA_WIDTH-1:0] bi [0:3][0:3];

    wire signed [ACC_WIDTH-1:0] cr [0:3][0:3];
    wire signed [ACC_WIDTH-1:0] ci [0:3][0:3];

    genvar r, c;

    // A row skew: delay row r by 3*r clock cycles.
    generate
        for (r = 0; r < 4; r = r + 1) begin : A_INPUT_SKEW
            if (r == 0) begin : DIRECT
                assign ar[r][0] =
                    $signed(a_real[r*DATA_WIDTH +: DATA_WIDTH]);
                assign ai[r][0] =
                    $signed(a_imag[r*DATA_WIDTH +: DATA_WIDTH]);
            end else begin : DELAYED
                localparam integer D = HOP_LATENCY*r;

                reg signed [DATA_WIDTH-1:0] pr [0:D-1];
                reg signed [DATA_WIDTH-1:0] pi [0:D-1];
                integer k;

                always @(posedge clk) begin
                    if (reset) begin
                        for (k = 0; k < D; k = k + 1) begin
                            pr[k] <= 0;
                            pi[k] <= 0;
                        end
                    end else begin
                        pr[0] <=
                            $signed(a_real[r*DATA_WIDTH +: DATA_WIDTH]);
                        pi[0] <=
                            $signed(a_imag[r*DATA_WIDTH +: DATA_WIDTH]);

                        for (k = 1; k < D; k = k + 1) begin
                            pr[k] <= pr[k-1];
                            pi[k] <= pi[k-1];
                        end
                    end
                end

                assign ar[r][0] = pr[D-1];
                assign ai[r][0] = pi[D-1];
            end
        end
    endgenerate

    // B column skew: delay column c by 3*c clock cycles.
    generate
        for (c = 0; c < 4; c = c + 1) begin : B_INPUT_SKEW
            if (c == 0) begin : DIRECT
                assign br[0][c] =
                    $signed(b_real[c*DATA_WIDTH +: DATA_WIDTH]);
                assign bi[0][c] =
                    $signed(b_imag[c*DATA_WIDTH +: DATA_WIDTH]);
            end else begin : DELAYED
                localparam integer D = HOP_LATENCY*c;

                reg signed [DATA_WIDTH-1:0] pr [0:D-1];
                reg signed [DATA_WIDTH-1:0] pi [0:D-1];
                integer k;

                always @(posedge clk) begin
                    if (reset) begin
                        for (k = 0; k < D; k = k + 1) begin
                            pr[k] <= 0;
                            pi[k] <= 0;
                        end
                    end else begin
                        pr[0] <=
                            $signed(b_real[c*DATA_WIDTH +: DATA_WIDTH]);
                        pi[0] <=
                            $signed(b_imag[c*DATA_WIDTH +: DATA_WIDTH]);

                        for (k = 1; k < D; k = k + 1) begin
                            pr[k] <= pr[k-1];
                            pi[k] <= pi[k-1];
                        end
                    end
                end

                assign br[0][c] = pr[D-1];
                assign bi[0][c] = pi[D-1];
            end
        end
    endgenerate

    // All 16 processing elements.
    generate
        for (r = 0; r < 4; r = r + 1) begin : PE_ROWS
            for (c = 0; c < 4; c = c + 1) begin : PE_COLS

                localparam integer VD = HOP_LATENCY*(r+c);
                wire pe_valid;

                // Match the enable to the operand arrival time.
                if (VD == 0) begin : VALID_DIRECT
                    assign pe_valid = accumulate_enable;
                end else begin : VALID_DELAY
                    reg [VD-1:0] vp;
                    integer v;

                    always @(posedge clk) begin
                        if (reset) begin
                            vp <= {VD{1'b0}};
                        end else begin
                            vp[0] <= accumulate_enable;
                            for (v = 1; v < VD; v = v + 1)
                                vp[v] <= vp[v-1];
                        end
                    end

                    assign pe_valid = vp[VD-1];
                end

                wire signed [DATA_WIDTH-1:0] ar_out;
                wire signed [DATA_WIDTH-1:0] ai_out;
                wire signed [DATA_WIDTH-1:0] br_out;
                wire signed [DATA_WIDTH-1:0] bi_out;

                complex_processing_element_gauss_pipelined #(
                    .DATA_WIDTH(DATA_WIDTH),
                    .FRAC_WIDTH(FRAC_WIDTH),
                    .ACC_WIDTH(ACC_WIDTH)
                ) pe (
                    .clk(clk),
                    .reset(reset),
                    .accumulate_enable(pe_valid),

                    .a_real_in(ar[r][c]),
                    .a_imag_in(ai[r][c]),
                    .b_real_in(br[r][c]),
                    .b_imag_in(bi[r][c]),

                    .a_real_out(ar_out),
                    .a_imag_out(ai_out),
                    .b_real_out(br_out),
                    .b_imag_out(bi_out),

                    .acc_real_out(cr[r][c]),
                    .acc_imag_out(ci[r][c])
                );

                // Forward A horizontally.
                if (c < 3) begin : CONNECT_A
                    assign ar[r][c+1] = ar_out;
                    assign ai[r][c+1] = ai_out;
                end

                // Forward B vertically.
                if (r < 3) begin : CONNECT_B
                    assign br[r+1][c] = br_out;
                    assign bi[r+1][c] = bi_out;
                end

                // Output layout: element (r,c) occupies index 4*r+c.
                assign c_real[((r*4+c)*ACC_WIDTH) +: ACC_WIDTH]
                    = cr[r][c];

                assign c_imag[((r*4+c)*ACC_WIDTH) +: ACC_WIDTH]
                    = ci[r][c];

            end
        end
    endgenerate

endmodule




