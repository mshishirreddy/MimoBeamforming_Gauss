from pathlib import Path
p=Path(r'C:\FPGA\Minipro\conventional_hil\nextstep\nextstep.srcs\sim_1\new\tb_conventional_vs_gauss.sv')
s=p.read_text(encoding='utf-8')
old='            repeat(40) @(negedge clk);'
if old not in s: raise SystemExit('array drain wait not found')
p.write_text(s.replace(old,'            repeat(8) @(negedge clk); // Six systolic hops + product register + accumulation edge.',1),encoding='utf-8',newline='\n')

p=Path(r'C:\FPGA\Minipro\conventional_hil\nextstep\nextstep.srcs\sim_1\new\tb_conventional_accelerator_axi_lite.sv')
s=p.read_text(encoding='utf-8')
marker='    // ----------------------------------------------------\n    // Main test\n    // ----------------------------------------------------\n'
idx=s.find(marker)
if idx<0: raise SystemExit('main marker not found')
prefix=s[:idx]
# Add matrix arrays, case_id and reference temporaries before the main block.
prefix=prefix.replace('    integer expected_imag;\n', '    integer expected_imag;\n    integer case_id;\n    reg signed [15:0] a_r [0:3][0:3];\n    reg signed [15:0] a_i [0:3][0:3];\n    reg signed [15:0] b_r [0:3][0:3];\n    reg signed [15:0] b_i [0:3][0:3];\n')
new=r'''    // ----------------------------------------------------
    // Deterministic matrices covering zero, Gram, random-like,
    // negative, and signed Q4.12 boundary behavior.
    // ----------------------------------------------------
    task build_matrix_case;
        input integer id;
        integer rr, cc;
        begin
            for (rr=0; rr<4; rr=rr+1) begin
                for (cc=0; cc<4; cc=cc+1) begin
                    case (id)
                        0: begin
                            a_r[rr][cc]=0; a_i[rr][cc]=0;
                            b_r[rr][cc]=0; b_i[rr][cc]=0;
                        end
                        1: begin
                            b_r[rr][cc]=(((rr*7+cc*3)%11)-5)*256;
                            b_i[rr][cc]=(((rr*5+cc*2)%9)-4)*128;
                        end
                        2: begin
                            a_r[rr][cc]=((rr*113+cc*211+97)%8193)-4096;
                            a_i[rr][cc]=((rr*317+cc*67+211)%8193)-4096;
                            b_r[rr][cc]=((rr*193+cc*151+23)%8193)-4096;
                            b_i[rr][cc]=((rr*71+cc*293+509)%8193)-4096;
                        end
                        3: begin
                            a_r[rr][cc]=((rr+cc)%2==0)?16'sh7fff:16'sh8000;
                            a_i[rr][cc]=((rr+2*cc)%2==0)?16'sh8000:16'sh7fff;
                            b_r[rr][cc]=((2*rr+cc)%2==0)?16'sh8000:16'sh7fff;
                            b_i[rr][cc]=((rr+cc)%2==0)?16'sh7fff:16'sh8000;
                        end
                        default: begin
                            a_r[rr][cc]=0; a_i[rr][cc]=0;
                            b_r[rr][cc]=0; b_i[rr][cc]=0;
                        end
                    endcase
                end
            end
            if (id==1) begin
                for (rr=0; rr<4; rr=rr+1)
                    for (cc=0; cc<4; cc=cc+1) begin
                        a_r[rr][cc]=b_r[cc][rr];
                        a_i[rr][cc]=-b_i[cc][rr];
                    end
            end
        end
    endtask

    task load_matrix_case;
        input integer id;
        integer rr, cc;
        reg [31:0] packed_word;
        begin
            build_matrix_case(id);
            for (rr=0; rr<4; rr=rr+1) begin
                for (cc=0; cc<4; cc=cc+1) begin
                    packed_word={a_i[rr][cc],a_r[rr][cc]};
                    write_indexed_word(rr*4+cc,packed_word);
                    packed_word={b_i[rr][cc],b_r[rr][cc]};
                    write_indexed_word(16+rr*4+cc,packed_word);
                end
            end
        end
    endtask

    task check_matrix_readback;
        integer rr, cc;
        reg [31:0] expected;
        begin
            for (rr=0; rr<4; rr=rr+1) begin
                for (cc=0; cc<4; cc=cc+1) begin
                    expected={a_i[rr][cc],a_r[rr][cc]};
                    read_indexed_word(rr*4+cc,read_data);
                    if (read_data!==expected) $fatal(1,"FAIL A readback case=%0d index=%0d",case_id,rr*4+cc);
                    expected={b_i[rr][cc],b_r[rr][cc]};
                    read_indexed_word(16+rr*4+cc,read_data);
                    if (read_data!==expected) $fatal(1,"FAIL B readback case=%0d index=%0d",case_id,16+rr*4+cc);
                end
            end
        end
    endtask

    task check_matrix_results;
        integer rr, cc, kk, base;
        reg signed [63:0] ar, ai, br, bi, raw_real, raw_imag, sum_real, sum_imag;
        reg signed [39:0] exp_real, exp_imag;
        reg [31:0] exp_high;
        begin
            for (rr=0; rr<4; rr=rr+1) begin
                for (cc=0; cc<4; cc=cc+1) begin
                    sum_real=0; sum_imag=0;
                    for (kk=0; kk<4; kk=kk+1) begin
                        ar=a_r[rr][kk]; ai=a_i[rr][kk];
                        br=b_r[kk][cc]; bi=b_i[kk][cc];
                        raw_real=(ar*br)-(ai*bi);
                        raw_imag=(ar*bi)+(ai*br);
                        // Match the specified per-term arithmetic >>> 12,
                        // then 40-bit modular accumulation.
                        sum_real=sum_real+(raw_real >>> 12);
                        sum_imag=sum_imag+(raw_imag >>> 12);
                    end
                    exp_real=sum_real[39:0];
                    exp_imag=sum_imag[39:0];
                    base=32+(rr*4+cc)*4;
                    read_indexed_word(base,read_data);
                    if(read_data!==exp_real[31:0]) $fatal(1,"FAIL case=%0d PE[%0d,%0d] real low got=%h expected=%h",case_id,rr,cc,read_data,exp_real[31:0]);
                    read_indexed_word(base+1,read_data);
                    exp_high={{24{exp_real[39]}},exp_real[39:32]};
                    if(read_data!==exp_high) $fatal(1,"FAIL case=%0d PE[%0d,%0d] real high got=%h expected=%h",case_id,rr,cc,read_data,exp_high);
                    read_indexed_word(base+2,read_data);
                    if(read_data!==exp_imag[31:0]) $fatal(1,"FAIL case=%0d PE[%0d,%0d] imag low got=%h expected=%h",case_id,rr,cc,read_data,exp_imag[31:0]);
                    read_indexed_word(base+3,read_data);
                    exp_high={{24{exp_imag[39]}},exp_imag[39:32]};
                    if(read_data!==exp_high) $fatal(1,"FAIL case=%0d PE[%0d,%0d] imag high got=%h expected=%h",case_id,rr,cc,read_data,exp_high);
                end
            end
            $display("PASS AXI case %0d: all 16 complex outputs match independent signed Q4.12 reference",case_id);
        end
    endtask

    // ----------------------------------------------------
    // Main test
    // ----------------------------------------------------
    initial begin
        s00_axi_aresetn=0;
        s00_axi_awaddr=0; s00_axi_awprot=0; s00_axi_awvalid=0;
        s00_axi_wdata=0; s00_axi_wstrb=0; s00_axi_wvalid=0;
        s00_axi_bready=1;
        s00_axi_araddr=0; s00_axi_arprot=0; s00_axi_arvalid=0;
        s00_axi_rready=1;
        errors=0;
        repeat(10) @(posedge s00_axi_aclk);
        @(negedge s00_axi_aclk); s00_axi_aresetn=1;
        repeat(5) @(posedge s00_axi_aclk);

        for(case_id=0;case_id<4;case_id=case_id+1) begin
            $display("Loading AXI matrix case %0d...",case_id);
            load_matrix_case(case_id);
            check_matrix_readback();
            axi_write(4'h0,32'h00000001);
            timeout_count=0; read_data=0;
            while(read_data[1]!==1'b1 && timeout_count<1000) begin
                axi_read(4'hC,read_data);
                timeout_count=timeout_count+1;
            end
            if(timeout_count>=1000) $fatal(1,"FAIL accelerator completion timeout case=%0d",case_id);
            check_matrix_results();
        end
        $display("PASS: four AXI matrices (zero, H^H*H, signed deterministic, Q4.12 boundaries); every 16x complex result checked.");
        $finish;
    end

    // Global simulation timeout
    initial begin
        #4000000;
        $fatal(1,"Global simulation timeout.");
    end

endmodule
'''
p.write_text(prefix+new,encoding='utf-8',newline='\n')
print('Updated standalone drain window and replaced single-case AXI test with four independent-reference cases.')
