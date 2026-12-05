from pathlib import Path
import re
root=Path(r'C:\FPGA\Minipro\conventional_hil')
src=root/'nextstep/nextstep.srcs/sources_1/new'
ip=root/'ip_repo/gauss_accelerator_axi_lite_1.0'
files=['complex_processing_element_conventional_fixed.v','complex_systolic_array_4x4_conventional_fixed.v','complex_systolic_array_4x4_conventional_scheduled.v']
for name in files:
    (ip/'hdl'/name).write_bytes((src/name).read_bytes())
xml=ip/'component.xml'
s=xml.read_text(encoding='utf-8-sig')
for name in files:
    old=f'../../nextstep/nextstep.srcs/sources_1/new/{name}'
    count=s.count(old)
    if count!=2: raise SystemExit(f'expected synth and sim references for {name}, got {count}')
    s=s.replace(old,f'hdl/{name}')
rev=re.search(r'<xilinx:coreRevision>(\d+)</xilinx:coreRevision>',s)
if not rev: raise SystemExit('core revision not found')
current=int(rev.group(1))
if current<8: s=s.replace(rev.group(0),'<xilinx:coreRevision>8</xilinx:coreRevision>',1)
elif current>8: raise SystemExit(f'unexpected cloned IP core revision {current}')
xml.write_text(s,encoding='utf-8',newline='\n')
print('Local package HDL copies synchronized; both synth/sim file sets now reference hdl/ and core revision is 8.')
