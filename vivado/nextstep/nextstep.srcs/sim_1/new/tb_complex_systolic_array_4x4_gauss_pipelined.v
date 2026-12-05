`timescale 1ns / 1ps

module tb_complex_systolic_array_4x4_gauss_pipelined;
    localparam DATA_WIDTH = 16;
    localparam ACC_WIDTH = 40;

    reg clk = 1'b0;
    reg reset = 1'b1;
    reg accumulate_enable = 1'b0;
    reg [4*DATA_WIDTH-1:0] a_real, a_imag;
    reg [4*DATA_WIDTH-1:0] b_real, b_imag;
    wire [16*ACC_WIDTH-1:0] c_real, c_imag;

    integer k, r, c, errors;
    integer golden_real;
    integer golden_imag;
    reg signed [ACC_WIDTH-1:0] got_real, got_imag;

    always #5 clk = ~clk;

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

    initial begin
        errors = 0;
        a_real = 0;
        a_imag = 0;
        b_real = 0;
        b_imag = 0;

        repeat (4) @(negedge clk);
        reset = 1'b0;

        // Stream A(i,k)=(k+1)+j(i+1), B(k,j)=(j+1)+j(k+1).
        for (k = 0; k < 4; k = k + 1) begin
            @(negedge clk);
            accumulate_enable = 1'b1;
            for (r = 0; r < 4; r = r + 1) begin
                a_real[r*DATA_WIDTH +: DATA_WIDTH] = (k+1)*4096;
                a_imag[r*DATA_WIDTH +: DATA_WIDTH] = (r+1)*4096;
            end
            for (c = 0; c < 4; c = c + 1) begin
                b_real[c*DATA_WIDTH +: DATA_WIDTH] = (c+1)*4096;
                b_imag[c*DATA_WIDTH +: DATA_WIDTH] = (k+1)*4096;
            end
        end

        @(negedge clk);
        accumulate_enable = 1'b0;
        a_real = 0;
        a_imag = 0;
        b_real = 0;
        b_imag = 0;
        repeat (40) @(negedge clk);

        $display("Checking pipelined Gauss systolic array...");
        for (r = 0; r < 4; r = r + 1) begin
            for (c = 0; c < 4; c = c + 1) begin
                got_real = $signed(c_real[((r*4+c)*ACC_WIDTH) +: ACC_WIDTH]);
                got_imag = $signed(c_imag[((r*4+c)*ACC_WIDTH) +: ACC_WIDTH]);
                golden_real = (c-r)*10*4096;
                golden_imag = (30+4*(r+1)*(c+1))*4096;
                $display("PE[%0d,%0d] REAL=%0d IMAG=%0d expected REAL=%0d IMAG=%0d",
                    r, c, got_real, got_imag, golden_real, golden_imag);
                if ((got_real !== golden_real) || (got_imag !== golden_imag)) begin
                    $display("FAIL PE[%0d,%0d]", r, c);
                    errors = errors + 1;
                end
            end
        end

        if (errors != 0)
            $fatal(1, "FAIL: %0d mismatched outputs", errors);
        $display("PASS: all 16 outputs match.");
        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "Standalone array simulation timeout.");
    end
endmodule
