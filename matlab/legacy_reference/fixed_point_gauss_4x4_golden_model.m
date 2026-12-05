clc;
clear;
close all;

%% =========================================================
%  Q4.12 FIXED-POINT GAUSS 4x4 MATRIX MULTIPLICATION
%
%  Golden reference model for the Verilog accelerator.
%
%  The arithmetic is intentionally written to match the
%  hardware:
%
%       Q4.12 x Q4.12
%              |
%              v
%          Q8.24 raw
%              |
%          Gauss equations
%              |
%        arithmetic scaling
%              |
%              v
%          Q?.12 result
%
% =========================================================

fprintf('====================================================\n');
fprintf('      Q4.12 GAUSS 4x4 GOLDEN MODEL\n');
fprintf('====================================================\n\n');


%% =========================================================
% Configuration
% ==========================================================

N = 4;

F = 12;

SCALE = 2^F;


%% =========================================================
% Test matrices
%
% Same matrices used in our verified Verilog testbench.
%
% A = B =
%
% [ 1+j1  2+j1  3+j1  4+j1 ]
% [ 1+j2  2+j2  3+j2  4+j2 ]
% [ 1+j3  2+j3  3+j3  4+j3 ]
% [ 1+j4  2+j4  3+j4  4+j4 ]
%
% ==========================================================

A = [
    1+1j, 2+1j, 3+1j, 4+1j;
    1+2j, 2+2j, 3+2j, 4+2j;
    1+3j, 2+3j, 3+3j, 4+3j;
    1+4j, 2+4j, 3+4j, 4+4j
];

B = A;


%% =========================================================
% Floating-point reference
% ==========================================================

C_float = A * B;


%% =========================================================
% Convert A and B to Q4.12 integer representation
% ==========================================================

A_real_int = round(real(A) * SCALE);
A_imag_int = round(imag(A) * SCALE);

B_real_int = round(real(B) * SCALE);
B_imag_int = round(imag(B) * SCALE);


%% =========================================================
% Allocate output
%
% These are stored as integer values representing Q?.12.
% ==========================================================

C_fixed_real = zeros(N,N);
C_fixed_imag = zeros(N,N);


%% =========================================================
% Fixed-point Gauss matrix multiplication
% ==========================================================

for i = 1:N

    for j = 1:N

        % Accumulator remains in Q?.12 integer scale
        acc_real = int64(0);
        acc_imag = int64(0);

        for k = 1:N

            % ------------------------------------------------
            % Fetch Q4.12 operands
            % ------------------------------------------------

            a = int64(A_real_int(i,k));
            b = int64(A_imag_int(i,k));

            c = int64(B_real_int(k,j));
            d = int64(B_imag_int(k,j));


            % ------------------------------------------------
            % Gauss multiplication
            %
            % p1 = ac
            % p2 = bd
            % p3 = (a+b)(c+d)
            % ------------------------------------------------

            p1 = a * c;
            p2 = b * d;

            p3 = (a + b) * (c + d);


            % ------------------------------------------------
            % Raw result
            %
            % Still has 24 fractional bits.
            % ------------------------------------------------

            real_raw = p1 - p2;

            imag_raw = p3 - p1 - p2;


            % ------------------------------------------------
            % Convert Q?.24 -> Q?.12
            %
            % MATLAB arithmetic shift equivalent:
            % divide by 2^12 and round toward negative
            % infinity using floor.
            % ------------------------------------------------

            real_scaled = floor(double(real_raw) / SCALE);
            imag_scaled = floor(double(imag_raw) / SCALE);


            % ------------------------------------------------
            % Accumulate in Q?.12 scale
            % ------------------------------------------------

            acc_real = acc_real + int64(real_scaled);
            acc_imag = acc_imag + int64(imag_scaled);

        end


        C_fixed_real(i,j) = acc_real;
        C_fixed_imag(i,j) = acc_imag;

    end

end


%% =========================================================
% Convert fixed-point result back to floating point
% ==========================================================

C_fixed = ...
    double(C_fixed_real) / SCALE + ...
    1j * double(C_fixed_imag) / SCALE;


%% =========================================================
% Display floating-point result
% ==========================================================

fprintf('Floating-point MATLAB result:\n\n');

for i = 1:N

    for j = 1:N

        fprintf('%10.4f + j%-10.4f   ', ...
            real(C_float(i,j)), ...
            imag(C_float(i,j)));

    end

    fprintf('\n');

end


%% =========================================================
% Display fixed-point result
% ==========================================================

fprintf('\n');
fprintf('Fixed-point MATLAB result:\n\n');

for i = 1:N

    for j = 1:N

        fprintf('%10.4f + j%-10.4f   ', ...
            real(C_fixed(i,j)), ...
            imag(C_fixed(i,j)));

    end

    fprintf('\n');

end


%% =========================================================
% Display raw Q4.12 integer result
% ==========================================================

fprintf('\n');
fprintf('Raw Q4.12 integer result:\n\n');

for i = 1:N

    for j = 1:N

        fprintf('%10d + j%-10d   ', ...
            C_fixed_real(i,j), ...
            C_fixed_imag(i,j));

    end

    fprintf('\n');

end


%% =========================================================
% Error calculation
% ==========================================================

real_error = abs(real(C_float) - real(C_fixed));

imag_error = abs(imag(C_float) - imag(C_fixed));

max_real_error = max(real_error(:));

max_imag_error = max(imag_error(:));


%% =========================================================
% Display error
% ==========================================================

fprintf('\n');
fprintf('====================================================\n');
fprintf('                    ERROR\n');
fprintf('====================================================\n');

fprintf('Maximum real error      = %.12f\n', ...
    max_real_error);

fprintf('Maximum imaginary error = %.12f\n', ...
    max_imag_error);


%% =========================================================
% Expected Verilog values
%
% These are the values that the Verilog testbench checks.
% ==========================================================

expected_real = [
     0,  10,  20,  30;
   -10,   0,  10,  20;
   -20, -10,   0,  10;
   -30, -20, -10,   0
];

expected_imag = [
    34, 38, 42, 46;
    38, 46, 54, 62;
    42, 54, 66, 78;
    46, 62, 78, 94
];


expected_real_int = expected_real * SCALE;
expected_imag_int = expected_imag * SCALE;


%% =========================================================
% Compare MATLAB fixed-point result against expected
% hardware values
% ==========================================================

if isequal(C_fixed_real, expected_real_int) && ...
   isequal(C_fixed_imag, expected_imag_int)

    fprintf('\n');
    fprintf('====================================================\n');
    fprintf('RESULT = PASS\n');
    fprintf('MATLAB fixed-point model matches the expected\n');
    fprintf('Verilog Q4.12 output.\n');
    fprintf('====================================================\n');

else

    fprintf('\n');
    fprintf('====================================================\n');
    fprintf('RESULT = FAIL\n');
    fprintf('MATLAB and expected hardware values differ.\n');
    fprintf('====================================================\n');

end