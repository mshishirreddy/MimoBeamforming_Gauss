% =========================================================================
% MATLAB File 1: Input Test Vector Generator
% Run BEFORE Vivado Simulation
% =========================================================================
clear; clc;

FRAC_BITS = 12;
SCALE = 2^FRAC_BITS; % 4096

% 1. Define Floating-Point Complex Inputs
A = 1.3333 + 0.7000i;
B = 2.1234 - 1.4567i;

% 2. Quantize to 16-bit Signed Q4.12
A_r_int = int16(round(real(A) * SCALE));
A_i_int = int16(round(imag(A) * SCALE));
B_r_int = int16(round(real(B) * SCALE));
B_i_int = int16(round(imag(B) * SCALE));

% 3. Pack Real/Imag into 32-bit Hex Strings ([31:16] Real | [15:0] Imag)
A_hex = sprintf('%04X%04X', typecast(A_r_int, 'uint16'), typecast(A_i_int, 'uint16'));
B_hex = sprintf('%04X%04X', typecast(B_r_int, 'uint16'), typecast(B_i_int, 'uint16'));

% 4. Write to Input Text File
fileID = fopen('test_vector_1x1.txt', 'w');
fprintf(fileID, '%s\n', A_hex);
fprintf(fileID, '%s\n', B_hex);
fclose(fileID);

fprintf('--> test_vector_1x1.txt successfully generated!\n');