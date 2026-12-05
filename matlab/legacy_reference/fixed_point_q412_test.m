clc;
clear;
close all;

%% ========================================================
%  Q4.12 FIXED-POINT RANDOM VERIFICATION
%  Complex Multiplication
% =========================================================

fprintf('=============================================\n');
fprintf('        Q4.12 RANDOM VERIFICATION\n');
fprintf('=============================================\n\n');

%% Fixed-point configuration

F = 12;                  % Number of fractional bits
SCALE = 2^F;             % 4096

numTests = 1000;         % Number of random tests

rng(1);                  % Repeatable random numbers

%% Error variables

max_real_error = 0;
max_imag_error = 0;

total_real_error = 0;
total_imag_error = 0;

%% ========================================================
%  Random Test Loop
% =========================================================

for k = 1:numTests

    % Generate random complex numbers
    %
    % Real and imaginary parts are between -1 and +1

    A = (2*rand - 1) + 1j*(2*rand - 1);
    B = (2*rand - 1) + 1j*(2*rand - 1);

    %% Floating-point multiplication

    C_float = A * B;

    %% ====================================================
    %  Convert A and B to Q4.12 integer representation
    % ====================================================

    A_real_int = round(real(A) * SCALE);
    A_imag_int = round(imag(A) * SCALE);

    B_real_int = round(real(B) * SCALE);
    B_imag_int = round(imag(B) * SCALE);

    %% ====================================================
    %  Fixed-point complex multiplication
    %
    %  (a + jb)(c + jd)
    %
    %  Real = ac - bd
    %  Imag = ad + bc
    % ====================================================

    real_product_int = ...
        A_real_int * B_real_int - ...
        A_imag_int * B_imag_int;

    imag_product_int = ...
        A_real_int * B_imag_int + ...
        A_imag_int * B_real_int;

    %% ====================================================
    %  Convert back to floating point
    %
    %  Each input has SCALE factor.
    %  Therefore product has SCALE^2.
    % ====================================================

    C_fixed_real = real_product_int / SCALE^2;
    C_fixed_imag = imag_product_int / SCALE^2;

    C_fixed = C_fixed_real + 1j*C_fixed_imag;

    %% ====================================================
    %  Calculate errors
    % ====================================================

    real_error = abs(real(C_float) - real(C_fixed));
    imag_error = abs(imag(C_float) - imag(C_fixed));

    %% Update maximum errors

    if real_error > max_real_error
        max_real_error = real_error;
    end

    if imag_error > max_imag_error
        max_imag_error = imag_error;
    end

    %% Update total errors

    total_real_error = total_real_error + real_error;
    total_imag_error = total_imag_error + imag_error;

end

%% ========================================================
%  Average errors
% =========================================================

average_real_error = total_real_error / numTests;
average_imag_error = total_imag_error / numTests;

%% ========================================================
%  Display Results
% =========================================================

fprintf('Fixed-point format     = Q4.12\n');
fprintf('Fractional bits        = %d\n', F);
fprintf('Scale                  = %d\n', SCALE);
fprintf('Number of tests        = %d\n\n', numTests);

fprintf('Maximum real error     = %.12f\n', max_real_error);
fprintf('Maximum imaginary error= %.12f\n', max_imag_error);

fprintf('\n');

fprintf('Average real error     = %.12f\n', average_real_error);
fprintf('Average imaginary error= %.12f\n', average_imag_error);

%% ========================================================
%  Pass / Fail
% =========================================================

fprintf('\n=============================================\n');

if max_real_error < 1e-3 && max_imag_error < 1e-3

    fprintf('RESULT: PASS\n');
    fprintf('Q4.12 provides sufficiently small error.\n');

else

    fprintf('RESULT: CHECK\n');
    fprintf('Error is larger than the selected threshold.\n');

end

fprintf('=============================================\n');