from pathlib import Path
import re
root = Path(r'C:\FPGA\Minipro\conventional_hil')
pe = root / r'nextstep\nextstep.srcs\sources_1\new\complex_processing_element_conventional_fixed.v'
array = root / r'nextstep\nextstep.srcs\sources_1\new\complex_systolic_array_4x4_conventional_fixed.v'
scheduler = root / r'nextstep\nextstep.srcs\sources_1\new\complex_systolic_array_4x4_conventional_scheduled.v'
controller = root / r'ip_repo\gauss_accelerator_axi_lite_1.0\hdl\gauss_accelerator_axi_lite_v1_0_S00_AXI.v'

pe.write_text('''`timescale 1ns / 1ps

module complex_processing_element_conventional_fixed #(
    parameter DATA_WIDTH = 16,
    parameter FRAC_WIDTH = 12,
    parameter ACC_WIDTH  = 40
)(
    input wire clk,
    input wire reset,
    input wire a_valid_in,
    output reg a_valid_out,
    input wire b_valid_in,
    output reg b_valid_out,
    input wire signed [DATA_WIDTH-1:0] a_real_in,
    input wire signed [DATA_WIDTH-1:0] a_imag_in,
    input wire signed [DATA_WIDTH-1:0] b_real_in,
    input wire signed [DATA_WIDTH-1:0] b_imag_in,
    output reg signed [DATA_WIDTH-1:0] a_real_out,
    output reg signed [DATA_WIDTH-1:0] a_imag_out,
    output reg signed [DATA_WIDTH-1:0] b_real_out,
    output reg signed [DATA_WIDTH-1:0] b_imag_out,
    output reg signed [ACC_WIDTH-1:0] acc_real_out,
    output reg signed [ACC_WIDTH-1:0] acc_imag_out
);
    // Full-precision 16x16 products and 33-bit complex recombination.
    wire signed [(2*DATA_WIDTH)-1:0] ac = a_real_in * b_real_in;
    wire signed [(2*DATA_WIDTH)-1:0] bd = a_imag_in * b_imag_in;
    wire signed [(2*DATA_WIDTH)-1:0] ad = a_real_in * b_imag_in;
    wire signed [(2*DATA_WIDTH)-1:0] bc = a_imag_in * b_real_in;

    wire signed [(2*DATA_WIDTH):0] ac_ext = ac;
    wire signed [(2*DATA_WIDTH):0] bd_ext = bd;
    wire signed [(2*DATA_WIDTH):0] ad_ext = ad;
    wire signed [(2*DATA_WIDTH):0] bc_ext = bc;
    wire signed [(2*DATA_WIDTH):0] real_raw = ac_ext - bd_ext;
    wire signed [(2*DATA_WIDTH):0] imag_raw = ad_ext + bc_ext;

    // Preserve arithmetic-shift truncation from Q8.24 to Q4.12, then
    // sign-extend to the 40-bit accumulator before registering the term.
    wire signed [(2*DATA_WIDTH):0] real_scaled = real_raw >>> FRAC_WIDTH;
    wire signed [(2*DATA_WIDTH):0] imag_scaled = imag_raw >>> FRAC_WIDTH;
    wire signed [ACC_WIDTH-1:0] real_acc = real_scaled;
    wire signed [ACC_WIDTH-1:0] imag_acc = imag_scaled;

    reg signed [ACC_WIDTH-1:0] real_term_reg;
    reg signed [ACC_WIDTH-1:0] imag_term_reg;
    reg term_valid_reg;

    always @(posedge clk) begin
        if (reset) begin
            a_real_out <= 0;
            a_imag_out <= 0;
            b_real_out <= 0;
            b_imag_out <= 0;
            a_valid_out <= 1'b0;
            b_valid_out <= 1'b0;
            real_term_reg <= 0;
            imag_term_reg <= 0;
            term_valid_reg <= 1'b0;
            acc_real_out <= 0;
            acc_imag_out <= 0;
        end else begin
            // Systolic operand and validity forwarding remains one cycle.
            a_real_out <= a_real_in;
            a_imag_out <= a_imag_in;
            b_real_out <= b_real_in;
            b_imag_out <= b_imag_in;
            a_valid_out <= a_valid_in;
            b_valid_out <= b_valid_in;

            // Register the exact scaled term between DSP arithmetic and
            // the 40-bit feedback adder. The delayed valid bit qualifies
            // that term exactly once on the following edge.
            real_term_reg <= real_acc;
            imag_term_reg <= imag_acc;
            term_valid_reg <= a_valid_in && b_valid_in;
            if (term_valid_reg) begin
                acc_real_out <= acc_real_out + real_term_reg;
                acc_imag_out <= acc_imag_out + imag_term_reg;
            end
        end
    end
endmodule
''', encoding='ascii', newline='\n')

s = array.read_text(encoding='utf-8')
s = s.replace('    input wire reset,\n', '    input wire reset,\n    input wire [3:0] a_valid_in,\n    input wire [3:0] b_valid_in,\n', 1)
wire_text = '    // Validity follows the same one-cycle systolic hops as each operand.\n'
for r in range(4):
    for c in range(3):
        wire_text += f'    wire a{r}{c}_valid;\n'
for r in range(3):
    for c in range(4):
        wire_text += f'    wire b{r}{c}_valid;\n'
s = s.replace('    // ROW 0\n', wire_text + '\n    // ROW 0\n', 1)
pat = re.compile(r'(\)\s+PE([0-3])([0-3])\s*\()(.*?)(\n\s*\);)', re.S)
seen = set()
def add_valid(m):
    body = m.group(4)
    r, c = int(m.group(2)), int(m.group(3))
    name = f'PE{r}{c}'
    seen.add(name)
    avin = f'a_valid_in[{r}]' if c == 0 else f'a{r}{c-1}_valid'
    avout = f'a{r}{c}_valid' if c < 3 else ''
    bvin = f'b_valid_in[{c}]' if r == 0 else f'b{r-1}{c}_valid'
    bvout = f'b{r}{c}_valid' if r < 3 else ''
    add = f'\n        .a_valid_in({avin}), .a_valid_out({avout}),\n        .b_valid_in({bvin}), .b_valid_out({bvout}),'
    body = re.sub(r'(\.reset\(reset\),)', r'\1' + add, body, count=1)
    if body == m.group(4):
        raise RuntimeError(f'failed to add validity ports at {name}')
    return m.group(1) + body + m.group(5)
s, n = pat.subn(add_valid, s)
if n != 16 or len(seen) != 16:
    raise RuntimeError(f'expected 16 PE instances, transformed {n}: {sorted(seen)}')
array.write_text(s, encoding='utf-8', newline='\n')

s = scheduler.read_text(encoding='utf-8')
s = s.replace('    wire signed [DATA_WIDTH-1:0] ar [0:3];', '    wire [3:0] av;\n    wire [3:0] bv;\n    wire signed [DATA_WIDTH-1:0] ar [0:3];', 1)
valid_lines = ['    assign av[0] = feed_valid;', '    assign bv[0] = feed_valid;']
for idx in range(1,4):
    valid_lines += [f'    reg [{idx-1}:0] av_pipe_{idx};', f'    reg [{idx-1}:0] bv_pipe_{idx};',
                    f'    always @(posedge clk) begin',
                    f'        if (reset) begin av_pipe_{idx} <= 0; bv_pipe_{idx} <= 0; end',
                    f'        else begin',
                    (f'            av_pipe_{idx} <= feed_valid; bv_pipe_{idx} <= feed_valid;' if idx == 1 else
                     f'            av_pipe_{idx} <= {{av_pipe_{idx}[{idx-2}:0], feed_valid}}; bv_pipe_{idx} <= {{bv_pipe_{idx}[{idx-2}:0], feed_valid}};'),
                    f'        end', f'    end',
                    f'    assign av[{idx}] = av_pipe_{idx}[{idx-1}];', f'    assign bv[{idx}] = bv_pipe_{idx}[{idx-1}];']
s = s.replace('    wire signed [DATA_WIDTH-1:0] ar [0:3];', '\n'.join(valid_lines) + '\n    wire signed [DATA_WIDTH-1:0] ar [0:3];', 1)
needle = '        .clk(clk), .reset(reset),\n'
if needle not in s:
    raise RuntimeError('scheduler base-array instantiation not found')
s = s.replace(needle, needle + '        .a_valid_in(av), .b_valid_in(bv),\n', 1)
scheduler.write_text(s, encoding='utf-8', newline='\n')

s = controller.read_text(encoding='utf-8')
s = s.replace('    reg [5:0] drain_count;\n', '    reg [5:0] drain_count;\n    // Six systolic hops to PE33, one term-register cycle, one accumulate cycle.\n    localparam [5:0] ARRAY_DRAIN_CYCLES = 6\'d8;\n', 1)
s = s.replace("if (drain_count == 6'd39) state <= ST_STORE;", "if (drain_count == (ARRAY_DRAIN_CYCLES - 1'b1)) state <= ST_STORE;", 1)
if '6\'d39' in s:
    raise RuntimeError('old drain count remains')
controller.write_text(s, encoding='utf-8', newline='\n')
print('Updated PE arithmetic pipeline, propagated A/B valid lanes through scheduler and PE fabric, and set drain to the verified 8-cycle wave/product/accumulate latency.')
