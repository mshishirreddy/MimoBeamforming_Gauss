function [C, accumReal, accumImag] = gauss_matmul_rtl_reference(A,B)
%GAUSS_MATMUL_RTL_REFERENCE Match the 4x4 Q4.12 Gauss accelerator arithmetic.
% Inputs are rounded to signed Q4.12. Each Gauss product is shifted right by
% 12 bits before the four terms are accumulated, matching the PE RTL.

if ~isequal(size(A),[4 4]) || ~isequal(size(B),[4 4])
    error('gauss_matmul_rtl_reference:Dimensions', ...
        'A and B must both be 4x4 matrices.');
end
if any(~isfinite(real(A(:)))) || any(~isfinite(imag(A(:)))) || ...
        any(~isfinite(real(B(:)))) || any(~isfinite(imag(B(:))))
    error('gauss_matmul_rtl_reference:Nonfinite', ...
        'A and B must contain only finite values.');
end

scale = 4096;
Ar = int64(round(real(A)*scale));
Ai = int64(round(imag(A)*scale));
Br = int64(round(real(B)*scale));
Bi = int64(round(imag(B)*scale));
values = [Ar(:);Ai(:);Br(:);Bi(:)];
if any(values < -32768 | values > 32767)
    error('gauss_matmul_rtl_reference:Range', ...
        'Inputs exceed the signed Q4.12 range [-8, 7.999755859375].');
end

C = complex(zeros(4,4),zeros(4,4));
accumReal = zeros(4,4,'int64');
accumImag = zeros(4,4,'int64');
for row = 1:4
    for col = 1:4
        accR = int64(0);
        accI = int64(0);
        for k = 1:4
            ar = Ar(row,k);
            ai = Ai(row,k);
            br = Br(k,col);
            bi = Bi(k,col);
            p1 = ar*br;
            p2 = ai*bi;
            p3 = (ar+ai)*(br+bi);
            realProduct = bitshift(p1-p2,-12);
            imagProduct = bitshift(p3-p1-p2,-12);
            accR = accR+realProduct;
            accI = accI+imagProduct;
        end
        accumReal(row,col) = accR;
        accumImag(row,col) = accI;
        C(row,col) = complex(double(accR)/scale,double(accI)/scale);
    end
end
end
