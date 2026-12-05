`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 14.10.2026 19:05:29
// Design Name: 
// Module Name: complex_systolic_benchmark_gauss_pipelined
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

module complex_systolic_benchmark_gauss_pipelined (
    input  wire clk,
    input  wire reset,
    output reg  done,
    output reg  pass
);

    localparam DATA_WIDTH = 16;
    localparam ACC_WIDTH  = 40;

    reg accumulate_enable;

    reg [4*DATA_WIDTH-1:0] a_real;
    reg [4*DATA_WIDTH-1:0] a_imag;
    reg [4*DATA_WIDTH-1:0] b_real;
    reg [4*DATA_WIDTH-1:0] b_imag;

    wire [16*ACC_WIDTH-1:0] c_real;
    wire [16*ACC_WIDTH-1:0] c_imag;

    reg [5:0] cycle_count;
    reg [1:0] k_index;

    integer r, c;
    reg signed [ACC_WIDTH-1:0] got_real, got_imag;
    reg signed [ACC_WIDTH-1:0] expected_real;
    reg signed [ACC_WIDTH-1:0] expected_imag;
    reg mismatch;

    complex_systolic_array_4x4_gauss_pipelined #(
        .DATA_WIDTH(DATA_WIDTH),
        .FRAC_WIDTH(12),
        .ACC_WIDTH(ACC_WIDTH)
    ) dut (
        .clk(clk),
        .reset(reset),
        .accumulate_enable(accumulate_enable),
        .a_real(a_real),
        .a_imag(a_imag),
        .b_real(b_real),
        .b_imag(b_imag),
        .c_real(c_real),
        .c_imag(c_imag)
    );

    // Internal test sequence and result checker.
    // Keep reset asserted for at least one clock edge.
    always @(posedge clk) begin
        if (reset) begin
            cycle_count      <= 0;
            k_index          <= 0;
            accumulate_enable <= 0;

            a_real <= 0;
            a_imag <= 0;
            b_real <= 0;
            b_imag <= 0;

            done <= 0;
            pass <= 0;
        end else if (!done) begin
            if (cycle_count < 4) begin
                // Stream k = 0, 1, 2, 3.
                accumulate_enable <= 1;
                k_index <= cycle_count[1:0];

                for (r = 0; r < 4; r = r + 1) begin
                    a_real[r*DATA_WIDTH +: DATA_WIDTH]
                        <= (cycle_count + 1) * 4096;
                    a_imag[r*DATA_WIDTH +: DATA_WIDTH]
                        <= (r + 1) * 4096;
                end

                for (c = 0; c < 4; c = c + 1) begin
                    b_real[c*DATA_WIDTH +: DATA_WIDTH]
                        <= (c + 1) * 4096;
                    b_imag[c*DATA_WIDTH +: DATA_WIDTH]
                        <= (cycle_count + 1) * 4096;
                end

            end else begin
                accumulate_enable <= 0;
                a_real <= 0;
                a_imag <= 0;
                b_real <= 0;
                b_imag <= 0;

                // Wait for skew and arithmetic pipelines to drain.
                if (cycle_count == 24) begin
                    mismatch = 0;

                    for (r = 0; r < 4; r = r + 1) begin
                        for (c = 0; c < 4; c = c + 1) begin
                            got_real = $signed(
                                c_real[((r*4+c)*ACC_WIDTH) +: ACC_WIDTH]
                            );
                            got_imag = $signed(
                                c_imag[((r*4+c)*ACC_WIDTH) +: ACC_WIDTH]
                            );

                            // Expected C = A*B, in Q4.12 accumulator units.
                            expected_real = 0;
                            expected_imag = 0;

                            case (r*4+c)
                                0:  begin expected_real=0;        expected_imag=139264; end
                                1:  begin expected_real=40960;    expected_imag=155648; end
                                2:  begin expected_real=81920;    expected_imag=172032; end
                                3:  begin expected_real=122880;   expected_imag=188416; end
                                4:  begin expected_real=-40960;   expected_imag=155648; end
                                5:  begin expected_real=0;        expected_imag=188416; end
                                6:  begin expected_real=40960;    expected_imag=221184; end
                                7:  begin expected_real=81920;    expected_imag=253952; end
                                8:  begin expected_real=-81920;   expected_imag=172032; end
                                9:  begin expected_real=-40960;   expected_imag=221184; end
                                10: begin expected_real=0;        expected_imag=270336; end
                                11: begin expected_real=40960;    expected_imag=319488; end
                                12: begin expected_real=-122880;  expected_imag=188416; end
                                13: begin expected_real=-81920;   expected_imag=253952; end
                                14: begin expected_real=-40960;   expected_imag=319488; end
                                15: begin expected_real=0;        expected_imag=385024; end
                            endcase

                            if ((got_real !== expected_real) ||
                                (got_imag !== expected_imag))
                                mismatch = 1;
                        end
                    end

                    pass <= !mismatch;
                    done <= 1;
                end
            end

            cycle_count <= cycle_count + 1;
        end
    end

endmodule

