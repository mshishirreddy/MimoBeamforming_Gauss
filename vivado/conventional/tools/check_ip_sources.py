from pathlib import Path
import xml.etree.ElementTree as ET
root=Path(r'C:\FPGA\Minipro\conventional_hil')
f=root/'ip_repo/gauss_accelerator_axi_lite_1.0/component.xml'
t=ET.parse(f)
ns={'s':'http://www.spiritconsortium.org/XMLSchema/SPIRIT/1685-2009'}
missing=[]
for node in t.findall('.//s:fileSets/s:fileSet/s:file/s:name',ns):
 name=node.text or ''
 if name.startswith('../../nextstep/') and not (f.parent/name).resolve().is_file(): missing.append(str((f.parent/name).resolve()))
print('XML parsed; missing packaged source paths:',missing)
if missing: raise SystemExit(2)
