from pathlib import Path
src=Path(r'C:\FPGA\Minipro\conventional_hil\nextstep\nextstep.srcs\sim_1\new\tb_gauss_accelerator_axi_lite.v')
dst=src.with_name('tb_conventional_accelerator_axi_lite.sv')
s=src.read_text(encoding='utf-8').replace('tb_gauss_accelerator_axi_lite','tb_conventional_accelerator_axi_lite').replace('All accelerator results matched.','All conventional accelerator results matched.')
dst.write_text(s,encoding='utf-8')
print(dst)
