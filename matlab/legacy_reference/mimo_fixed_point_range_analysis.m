clc;
clear;
close all;

%% =========================================================
%  4x4 MIMO FIXED-POINT DYNAMIC RANGE ANALYSIS
%
%  Purpose:
%  1. Generate realistic 4x4 Rayleigh channel matrices
%  2. Determine real/imaginary channel ranges
%  3. Determine complex multiplication ranges
%  4. Determine matrix-accumulation ranges
%  5. Check whether Q4.12 is suitable
%  6. Check required accumulator width
%
%  Current hardware architecture:
%       4x4 complex Gauss systolic array
%
%  Current proposed format:
%       Q4.12
%
% =========================================================

fprintf('====================================================\n');
fprintf('       4x4 MIMO FIXED-POINT RANGE ANALYSIS\n');
fprintf('====================================================\n\n');


%% =========================================================
% Configuration
% ==========================================================

Nt = 4;                  % Number of transmit antennas
Nr = 4;                  % Number of receive antennas

numChannels = 10000;     % Number of random channel matrices

F = 12;                  % Fractional bits
DATA_WIDTH = 16;        % Q4.12 input width
ACC_WIDTH = 40;          % Current accumulator width

SCALE = 2^F;


%% =========================================================
% Generate random seed
% ==========================================================

rng(1);


%% =========================================================
% Storage for range information
% ==========================================================

max_H_real = 0;
max_H_imag = 0;
max_H_abs  = 0;

max_A_real = 0;
max_A_imag = 0;

max_B_real = 0;
max_B_imag = 0;

max_product_real = 0;
max_product_imag = 0;

max_product_abs = 0;

max_acc_real = 0;
max_acc_imag = 0;

max_acc_abs = 0;


%% =========================================================
% Main simulation
% ==========================================================

for n = 1:numChannels

    % -----------------------------------------------------
    % Generate 4x4 Rayleigh fading channel
    %
    % Normalized complex Gaussian channel:
    %
    % H = (X + jY)/sqrt(2)
    %
    % This gives approximately unit average channel power.
    % -----------------------------------------------------

    H = (randn(Nr,Nt) + 1j*randn(Nr,Nt)) / sqrt(2);


    %% ----------------------------------------------------
    % Channel range
    % -----------------------------------------------------

    max_H_real = max(max_H_real, max(abs(real(H(:)))));
    max_H_imag = max(max_H_imag, max(abs(imag(H(:)))));
    max_H_abs  = max(max_H_abs,  max(abs(H(:))));


    %% ----------------------------------------------------
    % For this analysis we consider:
    %
    % A = H
    % B = H
    %
    % This gives us a conservative matrix-multiplication
    % range for the hardware architecture.
    % -----------------------------------------------------

    A = H;
    B = H;


    max_A_real = max(max_A_real, max(abs(real(A(:)))));
    max_A_imag = max(max_A_imag, max(abs(imag(A(:)))));

    max_B_real = max(max_B_real, max(abs(real(B(:)))));
    max_B_imag = max(max_B_imag, max(abs(imag(B(:)))));


    %% ----------------------------------------------------
    % Examine every complex multiplication
    %
    % A(i,k) * B(k,j)
    % -----------------------------------------------------

    for i = 1:Nr

        for j = 1:Nt

            acc = 0 + 1j*0;

            for k = 1:Nt

                a = A(i,k);
                b = B(k,j);

                % -----------------------------------------
                % Conventional complex multiplication
                % -----------------------------------------

                product = a * b;


                % Track product range

                max_product_real = max( ...
                    max_product_real, ...
                    abs(real(product)) );

                max_product_imag = max( ...
                    max_product_imag, ...
                    abs(imag(product)) );

                max_product_abs = max( ...
                    max_product_abs, ...
                    abs(product) );


                % -----------------------------------------
                % Accumulation
                % -----------------------------------------

                acc = acc + product;


                max_acc_real = max( ...
                    max_acc_real, ...
                    abs(real(acc)) );

                max_acc_imag = max( ...
                    max_acc_imag, ...
                    abs(imag(acc)) );

                max_acc_abs = max( ...
                    max_acc_abs, ...
                    abs(acc) );

            end

        end

    end

end


%% =========================================================
% Q4.12 range
% ==========================================================

Q4_12_MIN = -8;
Q4_12_MAX = 8 - 2^(-F);

Q4_12_RESOLUTION = 2^(-F);


%% =========================================================
% Required integer bits
% ==========================================================

required_input_integer_bits = ...
    ceil(log2(max([ ...
        max_H_real, ...
        max_H_imag, ...
        max_H_abs, ...
        1])));

required_acc_integer_bits = ...
    ceil(log2(max([ ...
        max_acc_real, ...
        max_acc_imag, ...
        1])));


%% =========================================================
% Theoretical accumulator requirement
% ==========================================================

%
% A and B each contain approximately unit-power
% Rayleigh channel coefficients.
%
% A 4-term complex dot product can be considerably
% larger than an individual channel coefficient.
%

theoretical_acc_max = 4 * max_H_abs^2;


%% =========================================================
% Display results
% ==========================================================

fprintf('\n');
fprintf('====================================================\n');
fprintf('                 SIMULATION SETUP\n');
fprintf('====================================================\n');

fprintf('Transmit antennas       = %d\n', Nt);
fprintf('Receive antennas        = %d\n', Nr);
fprintf('Channel matrices        = %d\n', numChannels);
fprintf('Input width             = %d bits\n', DATA_WIDTH);
fprintf('Fractional bits         = %d\n', F);
fprintf('Current accumulator     = %d bits\n', ACC_WIDTH);


fprintf('\n');
fprintf('====================================================\n');
fprintf('                 Q4.12 FORMAT\n');
fprintf('====================================================\n');

fprintf('Minimum value           = %.10f\n', Q4_12_MIN);
fprintf('Maximum value           = %.10f\n', Q4_12_MAX);
fprintf('Resolution              = %.10f\n', Q4_12_RESOLUTION);


fprintf('\n');
fprintf('====================================================\n');
fprintf('             CHANNEL RANGE RESULTS\n');
fprintf('====================================================\n');

fprintf('Maximum |Re(H)|         = %.10f\n', max_H_real);
fprintf('Maximum |Im(H)|         = %.10f\n', max_H_imag);
fprintf('Maximum |H|             = %.10f\n', max_H_abs);


fprintf('\n');
fprintf('====================================================\n');
fprintf('             OPERAND RANGE RESULTS\n');
fprintf('====================================================\n');

fprintf('Maximum |Re(A)|         = %.10f\n', max_A_real);
fprintf('Maximum |Im(A)|         = %.10f\n', max_A_imag);

fprintf('Maximum |Re(B)|         = %.10f\n', max_B_real);
fprintf('Maximum |Im(B)|         = %.10f\n', max_B_imag);


fprintf('\n');
fprintf('====================================================\n');
fprintf('           COMPLEX PRODUCT RANGE\n');
fprintf('====================================================\n');

fprintf('Maximum |Re(product)|   = %.10f\n', max_product_real);
fprintf('Maximum |Im(product)|   = %.10f\n', max_product_imag);
fprintf('Maximum |product|       = %.10f\n', max_product_abs);


fprintf('\n');
fprintf('====================================================\n');
fprintf('           ACCUMULATION RANGE\n');
fprintf('====================================================\n');

fprintf('Maximum |Re(acc)|       = %.10f\n', max_acc_real);
fprintf('Maximum |Im(acc)|       = %.10f\n', max_acc_imag);
fprintf('Maximum |acc|           = %.10f\n', max_acc_abs);


fprintf('\n');
fprintf('====================================================\n');
fprintf('         REQUIRED INTEGER BITS\n');
fprintf('====================================================\n');

fprintf('Input integer bits      = %d\n', ...
    required_input_integer_bits);

fprintf('Accumulator integer bits= %d\n', ...
    required_acc_integer_bits);


fprintf('\n');
fprintf('====================================================\n');
fprintf('       THEORETICAL ACCUMULATOR CHECK\n');
fprintf('====================================================\n');

fprintf('4*max(|H|)^2            = %.10f\n', ...
    theoretical_acc_max);


%% =========================================================
% Check Q4.12 input range
% ==========================================================

fprintf('\n');
fprintf('====================================================\n');
fprintf('              Q4.12 SAFETY CHECK\n');
fprintf('====================================================\n');

if max_H_real < Q4_12_MAX && ...
   max_H_imag < Q4_12_MAX

    fprintf('Channel real/imag values fit inside Q4.12.\n');
    fprintf('INPUT FORMAT: PASS\n');

else

    fprintf('Channel values exceed Q4.12 range.\n');
    fprintf('INPUT FORMAT: CHECK\n');

end


%% =========================================================
% Check accumulator
% ==========================================================

acc_limit = 2^(ACC_WIDTH-1);

if max_acc_real * SCALE < acc_limit && ...
   max_acc_imag * SCALE < acc_limit

    fprintf('Observed accumulation fits in %d-bit accumulator.\n', ...
        ACC_WIDTH);

    fprintf('ACCUMULATOR: PASS\n');

else

    fprintf('Observed accumulation exceeds %d-bit accumulator.\n', ...
        ACC_WIDTH);

    fprintf('ACCUMULATOR: CHECK\n');

end


fprintf('\n');
fprintf('====================================================\n');
fprintf('                    ANALYSIS DONE\n');
fprintf('====================================================\n');