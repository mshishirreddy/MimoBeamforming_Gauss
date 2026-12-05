`timescale 1ns / 1ps
module tb_conventional_vs_gauss;
    localparam DW=16, AW=40;
    reg clk=0, reset=1, feed_valid=0;
    reg [4*DW-1:0] ar_bus=0, ai_bus=0, br_bus=0, bi_bus=0;
    wire [16*AW-1:0] conventional_real, conventional_imag;
    wire [16*AW-1:0] gauss_real, gauss_imag;
    reg signed [15:0] a_r[0:3][0:3], a_i[0:3][0:3];
    reg signed [15:0] b_r[0:3][0:3], b_i[0:3][0:3];
    reg signed [63:0] gold_r[0:3][0:3], gold_i[0:3][0:3];
    reg signed [63:0] raw_r, raw_i, sum_r, sum_i;
    reg signed [39:0] got_r, got_i;
    integer i,j,k,errors,case_id,seed;

    always #5 clk=~clk;

    complex_systolic_array_4x4_conventional_scheduled #(.DATA_WIDTH(DW),.FRAC_WIDTH(12),.ACC_WIDTH(AW)) conventional (
        .clk(clk),.reset(reset),.feed_valid(feed_valid),
        .a_real(ar_bus),.a_imag(ai_bus),.b_real(br_bus),.b_imag(bi_bus),
        .c_real(conventional_real),.c_imag(conventional_imag));
    complex_systolic_array_4x4_gauss_pipelined #(.DATA_WIDTH(DW),.FRAC_WIDTH(12),.ACC_WIDTH(AW)) gauss (
        .clk(clk),.reset(reset),.accumulate_enable(feed_valid),
        .a_real(ar_bus),.a_imag(ai_bus),.b_real(br_bus),.b_imag(bi_bus),
        .c_real(gauss_real),.c_imag(gauss_imag));

    function automatic signed [63:0] mul16(input signed [15:0] x,input signed [15:0] y);
        reg signed [63:0] xx,yy;
        begin xx=x; yy=y; mul16=xx*yy; end
    endfunction

    task automatic check_case(input integer id);
        begin
            for (i=0;i<4;i=i+1) for (j=0;j<4;j=j+1) begin
                sum_r=0; sum_i=0;
                for (k=0;k<4;k=k+1) begin
                    raw_r=mul16(a_r[i][k],b_r[k][j])-mul16(a_i[i][k],b_i[k][j]);
                    raw_i=mul16(a_r[i][k],b_i[k][j])+mul16(a_i[i][k],b_r[k][j]);
                    sum_r=sum_r+(raw_r >>> 12);
                    sum_i=sum_i+(raw_i >>> 12);
                end
                gold_r[i][j]=sum_r; gold_i[i][j]=sum_i;
            end
            reset=1; feed_valid=0; ar_bus=0; ai_bus=0; br_bus=0; bi_bus=0;
            repeat(4) @(posedge clk);
            @(negedge clk); reset=0;
            for (k=0;k<4;k=k+1) begin
                feed_valid=1;
                for (i=0;i<4;i=i+1) begin
                    ar_bus[i*DW +: DW]=a_r[i][k];
                    ai_bus[i*DW +: DW]=a_i[i][k];
                end
                for (j=0;j<4;j=j+1) begin
                    br_bus[j*DW +: DW]=b_r[k][j];
                    bi_bus[j*DW +: DW]=b_i[k][j];
                end
                @(negedge clk);
            end
            feed_valid=0; ar_bus=0; ai_bus=0; br_bus=0; bi_bus=0;
            repeat(8) @(negedge clk); // Six systolic hops + product register + accumulation edge.
            // Check the revised conventional latency before waiting for the
            // reference Gauss array's longer pipeline to finish.
            for (i=0;i<4;i=i+1) for (j=0;j<4;j=j+1) begin
                got_r=$signed(conventional_real[((i*4+j)*AW) +: AW]);
                got_i=$signed(conventional_imag[((i*4+j)*AW) +: AW]);
                if ((got_r !== $signed(gold_r[i][j][39:0])) ||
                    (got_i !== $signed(gold_i[i][j][39:0])))
                    $fatal(1,"FAIL conventional early result case=%0d PE[%0d,%0d]",id,i,j);
            end
            repeat(40) @(negedge clk); // Preserve the Gauss reference latency.
            errors=0;
            for (i=0;i<4;i=i+1) for (j=0;j<4;j=j+1) begin
                got_r=$signed(conventional_real[((i*4+j)*AW) +: AW]);
                got_i=$signed(conventional_imag[((i*4+j)*AW) +: AW]);
                if ((got_r !== $signed(gold_r[i][j][39:0])) || (got_i !== $signed(gold_i[i][j][39:0]))) begin
                    $display("FAIL conventional case=%0d PE[%0d,%0d] got=(%0d,%0d) expected=(%0d,%0d)",id,i,j,got_r,got_i,gold_r[i][j],gold_i[i][j]); errors=errors+1;
                end
                got_r=$signed(gauss_real[((i*4+j)*AW) +: AW]);
                got_i=$signed(gauss_imag[((i*4+j)*AW) +: AW]);
                if ((got_r !== $signed(gold_r[i][j][39:0])) || (got_i !== $signed(gold_i[i][j][39:0]))) begin
                    $display("FAIL gauss case=%0d PE[%0d,%0d] got=(%0d,%0d) expected=(%0d,%0d)",id,i,j,got_r,got_i,gold_r[i][j],gold_i[i][j]); errors=errors+1;
                end
            end
            if (errors != 0) $fatal(1,"FAIL case %0d had %0d mismatches",id,errors);
            $display("PASS case %0d: all 16 conventional and Gauss results match independent Q4.12 reference",id);
        end
    endtask

    initial begin
        errors=0; seed=32'h4612A91;
        // Zero matrix and reset/clear behavior.
        for(i=0;i<4;i=i+1) for(j=0;j<4;j=j+1) begin a_r[i][j]=0; a_i[i][j]=0; b_r[i][j]=0; b_i[i][j]=0; end
        check_case(0);
        // Representative Gram matrix H^H*H, with H entries quantized to Q4.12.
        for(i=0;i<4;i=i+1) for(j=0;j<4;j=j+1) begin
            b_r[i][j]=(((i*7+j*3)%11)-5)*256;
            b_i[i][j]=(((i*5+j*2)%9)-4)*128;
        end
        for(i=0;i<4;i=i+1) for(j=0;j<4;j=j+1) begin a_r[i][j]=b_r[j][i]; a_i[i][j]=-b_i[j][i]; end
        check_case(1);
        // Perturbed channel estimate Gram matrix Hhat^H*Hhat.
        for(i=0;i<4;i=i+1) for(j=0;j<4;j=j+1) begin
            b_r[i][j]=b_r[i][j]+((i+j)%3-1)*19;
            b_i[i][j]=b_i[i][j]+((2*i+j)%3-1)*17;
        end
        for(i=0;i<4;i=i+1) for(j=0;j<4;j=j+1) begin a_r[i][j]=b_r[j][i]; a_i[i][j]=-b_i[j][i]; end
        check_case(2);
        // Deterministic random signed matrices in a supported interior range.
        for(i=0;i<4;i=i+1) for(j=0;j<4;j=j+1) begin
            a_r[i][j]=$signed(($urandom(seed)%8193)-4096); a_i[i][j]=$signed(($urandom(seed)%8193)-4096);
            b_r[i][j]=$signed(($urandom(seed)%8193)-4096); b_i[i][j]=$signed(($urandom(seed)%8193)-4096);
        end
        check_case(3);
        // Negative-only values exercise signed products and arithmetic shifts.
        for(i=0;i<4;i=i+1) for(j=0;j<4;j=j+1) begin
            a_r[i][j]=-4096-i*127-j*31; a_i[i][j]=-2048-i*89-j*17;
            b_r[i][j]=-3072-i*53-j*29; b_i[i][j]=-1024-i*71-j*13;
        end
        check_case(4);
        // Supported Q4.12 boundaries, including -32768 and +32767.
        for(i=0;i<4;i=i+1) for(j=0;j<4;j=j+1) begin
            a_r[i][j]=((i+j)%2==0)?16'sh7fff:16'sh8000;
            a_i[i][j]=((i+2*j)%2==0)?16'sh8000:16'sh7fff;
            b_r[i][j]=((2*i+j)%2==0)?16'sh8000:16'sh7fff;
            b_i[i][j]=((i+j)%2==0)?16'sh8000:16'sh7fff;
        end
        check_case(5);
        $display("PASS: 6 matrix cases, 96 PE outputs per variant, independent fixed-point reference.");
        $finish;
    end
    initial begin #200000; $fatal(1,"FAIL simulation timeout"); end
endmodule
