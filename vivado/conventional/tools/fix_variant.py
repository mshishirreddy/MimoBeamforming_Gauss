from pathlib import Path
import re
root=Path(r'C:\FPGA\Minipro\conventional_hil')
comp=root/'ip_repo/gauss_accelerator_axi_lite_1.0/component.xml'
s=comp.read_text(encoding='utf-8')
s=re.sub(r'\s*<spirit:file>\s*<spirit:name></spirit:name>.*?</spirit:file>', '', s, flags=re.S)
assert '<spirit:name></spirit:name>' not in s
comp.write_text(s,encoding='utf-8')
axi=root/'ip_repo/gauss_accelerator_axi_lite_1.0/hdl/gauss_accelerator_axi_lite_v1_0_S00_AXI.v'
s=axi.read_text(encoding='utf-8')
old='.accumulate_enable(accumulate_enable),'
if old in s: s=s.replace(old,'.feed_valid(accumulate_enable),')
assert '.feed_valid(accumulate_enable),' in s
axi.write_text(s,encoding='utf-8')
wrapper=root/'nextstep/nextstep.srcs/sources_1/new/complex_systolic_array_4x4_conventional_scheduled.v'
s=wrapper.read_text(encoding='ascii')
for v in ['a_real','a_imag','b_real','b_imag']:
    for i in range(4):
        direct=f'assign {v[0]}r[{i}] = $signed({v}[{i}*DATA_WIDTH +: DATA_WIDTH]);' if v.startswith('a_') else f'assign {v[0]}i[{i}] = $signed({v}[{i}*DATA_WIDTH +: DATA_WIDTH]);'
# Gate direct lane zero.
s=s.replace('assign ar[0] = $signed(a_real[0*DATA_WIDTH +: DATA_WIDTH]);',"assign ar[0] = feed_valid ? $signed(a_real[0*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};")
s=s.replace('assign ai[0] = $signed(a_imag[0*DATA_WIDTH +: DATA_WIDTH]);',"assign ai[0] = feed_valid ? $signed(a_imag[0*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};")
s=s.replace('assign br[0] = $signed(b_real[0*DATA_WIDTH +: DATA_WIDTH]);',"assign br[0] = feed_valid ? $signed(b_real[0*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};")
s=s.replace('assign bi[0] = $signed(b_imag[0*DATA_WIDTH +: DATA_WIDTH]);',"assign bi[0] = feed_valid ? $signed(b_imag[0*DATA_WIDTH +: DATA_WIDTH]) : {DATA_WIDTH{1'b0}};")
for r in (1,2,3):
    for base,port in [('ar','a_real'),('ai','a_imag')]:
        old=f'{base}_pipe_{r}[0] <= $signed({port}[{r}*DATA_WIDTH +: DATA_WIDTH]);'
        new=f"{base}_pipe_{r}[0] <= feed_valid ? $signed({port}[{r}*DATA_WIDTH +: DATA_WIDTH]) : {{DATA_WIDTH{{1'b0}}}};"
        s=s.replace(old,new)
for c in (1,2,3):
    for base,port in [('br','b_real'),('bi','b_imag')]:
        old=f'{base}_pipe_{c}[0] <= $signed({port}[{c}*DATA_WIDTH +: DATA_WIDTH]);'
        new=f"{base}_pipe_{c}[0] <= feed_valid ? $signed({port}[{c}*DATA_WIDTH +: DATA_WIDTH]) : {{DATA_WIDTH{{1'b0}}}};"
        s=s.replace(old,new)
wrapper.write_text(s,encoding='ascii')
print('Fixed local IP metadata and added non-feed operand gating.')
