from pathlib import Path
p=Path(r'C:\FPGA\Minipro\conventional_hil\nextstep\nextstep.srcs\sim_1\new\tb_conventional_vs_gauss.sv')
s=p.read_text(encoding='utf-8')
old='''            repeat(8) @(negedge clk); // Six systolic hops + product register + accumulation edge.
            errors=0;
            for (i=0;i<4;i=i+1) for (j=0;j<4;j=j+1) begin
'''
new='''            repeat(8) @(negedge clk); // Six systolic hops + product register + accumulation edge.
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
'''
if old not in s: raise SystemExit('expected wait/check sequence not found')
p.write_text(s.replace(old,new,1),encoding='utf-8',newline='\n')
print('Array TB now checks conventional results at 8 drain cycles and Gauss after its legacy 40-cycle wait.')
