from pathlib import Path
import re

root = Path(r'C:\FPGA\Minipro\conventional_hil')
project = root / 'nextstep'
rtl = project / 'nextstep.srcs' / 'sources_1' / 'new'
ipdir = root / 'ip_repo' / 'gauss_accelerator_axi_lite_1.0'

# Add a conventional-only wavefront scheduler. Each A row and B column is
# delayed by its row/column index; the one-register PE hops then align A(i,k)
# and B(k,j) at PE(i,j). Inputs are zeroed after FEED; the controller resets
# accumulators at each start.
lines = [
'`timescale 1ns / 1ps',
'module complex_systolic_array_4x4_conventional_scheduled #(',
'    parameter DATA_WIDTH = 16,',
'    parameter FRAC_WIDTH = 12,',
'    parameter ACC_WIDTH = 40',
')(',
'    input wire clk,',
'    input wire reset,',
'    input wire feed_valid,',
'    input wire [4*DATA_WIDTH-1:0] a_real,',
'    input wire [4*DATA_WIDTH-1:0] a_imag,',
'    input wire [4*DATA_WIDTH-1:0] b_real,',
'    input wire [4*DATA_WIDTH-1:0] b_imag,',
'    output wire [16*ACC_WIDTH-1:0] c_real,',
'    output wire [16*ACC_WIDTH-1:0] c_imag',
');',
'    wire signed [DATA_WIDTH-1:0] ar [0:3];',
'    wire signed [DATA_WIDTH-1:0] ai [0:3];',
'    wire signed [DATA_WIDTH-1:0] br [0:3];',
'    wire signed [DATA_WIDTH-1:0] bi [0:3];',
'    wire signed [ACC_WIDTH-1:0] cr [0:3][0:3];',
'    wire signed [ACC_WIDTH-1:0] ci [0:3][0:3];',
''
]
for r in range(4):
    if r == 0:
        lines += [f'    assign ar[{r}] = $signed(a_real[{r}*DATA_WIDTH +: DATA_WIDTH]);',
                  f'    assign ai[{r}] = $signed(a_imag[{r}*DATA_WIDTH +: DATA_WIDTH]);']
    else:
        lines += [f'    reg signed [DATA_WIDTH-1:0] ar_pipe_{r} [0:{r-1}];',
                  f'    reg signed [DATA_WIDTH-1:0] ai_pipe_{r} [0:{r-1}];',
                  f'    integer ka{r};',
                  '    always @(posedge clk) begin',
                  '        if (reset) begin',
                  f'            for (ka{r}=0; ka{r}<{r}; ka{r}=ka{r}+1) begin ar_pipe_{r}[ka{r}]<=0; ai_pipe_{r}[ka{r}]<=0; end',
                  '        end else begin',
                  f'            ar_pipe_{r}[0] <= $signed(a_real[{r}*DATA_WIDTH +: DATA_WIDTH]);',
                  f'            ai_pipe_{r}[0] <= $signed(a_imag[{r}*DATA_WIDTH +: DATA_WIDTH]);',
                  f'            for (ka{r}=1; ka{r}<{r}; ka{r}=ka{r}+1) begin ar_pipe_{r}[ka{r}]<=ar_pipe_{r}[ka{r}-1]; ai_pipe_{r}[ka{r}]<=ai_pipe_{r}[ka{r}-1]; end',
                  '        end',
                  '    end',
                  f'    assign ar[{r}] = ar_pipe_{r}[{r-1}];',
                  f'    assign ai[{r}] = ai_pipe_{r}[{r-1}];']
for c in range(4):
    if c == 0:
        lines += [f'    assign br[{c}] = $signed(b_real[{c}*DATA_WIDTH +: DATA_WIDTH]);',
                  f'    assign bi[{c}] = $signed(b_imag[{c}*DATA_WIDTH +: DATA_WIDTH]);']
    else:
        lines += [f'    reg signed [DATA_WIDTH-1:0] br_pipe_{c} [0:{c-1}];',
                  f'    reg signed [DATA_WIDTH-1:0] bi_pipe_{c} [0:{c-1}];',
                  f'    integer kb{c};',
                  '    always @(posedge clk) begin',
                  '        if (reset) begin',
                  f'            for (kb{c}=0; kb{c}<{c}; kb{c}=kb{c}+1) begin br_pipe_{c}[kb{c}]<=0; bi_pipe_{c}[kb{c}]<=0; end',
                  '        end else begin',
                  f'            br_pipe_{c}[0] <= $signed(b_real[{c}*DATA_WIDTH +: DATA_WIDTH]);',
                  f'            bi_pipe_{c}[0] <= $signed(b_imag[{c}*DATA_WIDTH +: DATA_WIDTH]);',
                  f'            for (kb{c}=1; kb{c}<{c}; kb{c}=kb{c}+1) begin br_pipe_{c}[kb{c}]<=br_pipe_{c}[kb{c}-1]; bi_pipe_{c}[kb{c}]<=bi_pipe_{c}[kb{c}-1]; end',
                  '        end',
                  '    end',
                  f'    assign br[{c}] = br_pipe_{c}[{c-1}];',
                  f'    assign bi[{c}] = bi_pipe_{c}[{c-1}];']
lines += ['', '    complex_systolic_array_4x4_conventional_fixed #(',
          '        .DATA_WIDTH(DATA_WIDTH), .FRAC_WIDTH(FRAC_WIDTH), .ACC_WIDTH(ACC_WIDTH)',
          '    ) array (', '        .clk(clk), .reset(reset),']
ports = []
for r in range(4):
    ports += [f'        .a{r}_real_in(ar[{r}]), .a{r}_imag_in(ai[{r}])']
for c in range(4):
    ports += [f'        .b{c}_real_in(br[{c}]), .b{c}_imag_in(bi[{c}])']
for r in range(4):
    for c in range(4):
        ports += [f'        .c{r}{c}_real(cr[{r}][{c}]), .c{r}{c}_imag(ci[{r}][{c}])']
lines += [',\n'.join(ports), '    );', '']
for r in range(4):
    for c in range(4):
        idx = 4*r+c
        lines += [f'    assign c_real[{idx}*ACC_WIDTH +: ACC_WIDTH] = cr[{r}][{c}];',
                  f'    assign c_imag[{idx}*ACC_WIDTH +: ACC_WIDTH] = ci[{r}][{c}];']
lines += ['endmodule', '']
(rtl / 'complex_systolic_array_4x4_conventional_scheduled.v').write_text('\n'.join(lines), encoding='ascii')

# Retarget only the isolated package's AXI controller.
axi = ipdir / 'hdl' / 'gauss_accelerator_axi_lite_v1_0_S00_AXI.v'
text = axi.read_text(encoding='utf-8')
old = 'complex_systolic_array_4x4_gauss_pipelined #('
assert text.count(old) == 1
text = text.replace(old, 'complex_systolic_array_4x4_conventional_scheduled #(')
axi.write_text(text, encoding='utf-8')

# Add local conventional sources to both packaged HDL file sets, replacing the
# Gauss PE/array file entries. Keep all edits local to conventional_hil.
component = ipdir / 'component.xml'
xml = component.read_text(encoding='utf-8')
gauss_files = [
'../../nextstep/nextstep.srcs/sources_1/new/complex_systolic_array_4x4_gauss_pipelined.v',
'../../nextstep/nextstep.srcs/sources_1/new/complex_processing_element_gauss_pipelined.v']
for name in gauss_files:
    xml = xml.replace(name, '')
# Add sources after the AXI wrapper source in synthesis set.
needle = '      <spirit:file>\n        <spirit:name>hdl/gauss_accelerator_axi_lite_v1_0.v</spirit:name>\n        <spirit:fileType>verilogSource</spirit:fileType>\n        <spirit:userFileType>CHECKSUM_36178f7c</spirit:userFileType>\n      </spirit:file>'
assert xml.count(needle) == 1
extra = needle + ''.join(
    '\n      <spirit:file>\n        <spirit:name>' + f'../../nextstep/nextstep.srcs/sources_1/new/{name}' + '</spirit:name>\n'
    '        <spirit:fileType>verilogSource</spirit:fileType>\n'
    '        <spirit:logicalName>xil_defaultlib</spirit:logicalName>\n      </spirit:file>'
    for name in ['complex_processing_element_conventional_fixed.v',
                 'complex_systolic_array_4x4_conventional_fixed.v',
                 'complex_systolic_array_4x4_conventional_scheduled.v'])
xml = xml.replace(needle, extra, 1)
# Behavioral view requires array dependencies too.
needle2 = '      <spirit:file>\n        <spirit:name>hdl/gauss_accelerator_axi_lite_v1_0.v</spirit:name>\n        <spirit:fileType>verilogSource</spirit:fileType>\n      </spirit:file>'
assert xml.count(needle2) == 1
extra2 = needle2 + ''.join(
    '\n      <spirit:file>\n        <spirit:name>' + f'../../nextstep/nextstep.srcs/sources_1/new/{name}' + '</spirit:name>\n'
    '        <spirit:fileType>verilogSource</spirit:fileType>\n'
    '        <spirit:logicalName>xil_defaultlib</spirit:logicalName>\n      </spirit:file>'
    for name in ['complex_processing_element_conventional_fixed.v',
                 'complex_systolic_array_4x4_conventional_fixed.v',
                 'complex_systolic_array_4x4_conventional_scheduled.v'])
xml = xml.replace(needle2, extra2, 1)
xml = xml.replace('Gauss Accelerator AXI Lite', 'Conventional Accelerator AXI Lite')
xml = xml.replace('pipelined Gauss systolic array', 'conventional fixed-point systolic array')
component.write_text(xml, encoding='utf-8')

# Avoid using the inherited incremental checkpoint in the conventional run.
xpr = project / 'nextstep.xpr'
text = xpr.read_text(encoding='utf-8')
text = re.sub(r' AutoIncrementalCheckpoint="true" IncrementalCheckpoint="[^"]*"', ' AutoIncrementalCheckpoint="false"', text)
xpr.write_text(text, encoding='utf-8')
print('Created scheduled wrapper and retargeted isolated AXI IP.')
