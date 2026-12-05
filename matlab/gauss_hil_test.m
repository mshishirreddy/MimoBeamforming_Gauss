function gauss_hil_test(portName)
% Run after the FPGA firmware is programmed and executing.
% Request: GM4X + 128 payload bytes + CRC16-CCITT-FALSE LE.
% Response: GR4X + status + 256 result bytes + CRC16 over status+result.
    if nargin<1, portName="COM8"; end
    assert(crc16ccitt(uint8('123456789')) == hex2dec('29B1'), ...
    'CRC self-test failed!');
    disp('CRC self-test PASS');

% Offline request-packet test (does not need the board)
A_test = complex(ones(4,4), ones(4,4));
B_test = complex(2*ones(4,4), -ones(4,4));

req_test = makeRequest(A_test, B_test);

assert(numel(req_test) == 134, 'Request must be 134 bytes.');
assert(isequal(req_test(1:4), uint8('GM4X')), ...
    'Request header is incorrect.');

crc_stored = uint16(req_test(133)) + ...
    bitshift(uint16(req_test(134)), 8);
crc_calculated = crc16ccitt(req_test(5:132));

assert(crc_stored == crc_calculated, ...
    'Request packet CRC mismatch.');

disp('Request packet test PASS: 134 bytes, header and CRC valid.');
% Offline Q4.12 encoding test
q = round(real(A_test(1,1))*4096);
assert(q == 4096, 'Q4.12 real encoding failed.');

qImag = round(imag(A_test(1,1))*4096);
assert(qImag == 4096, 'Q4.12 imaginary encoding failed.');

% Verify signed 16-bit little-endian packing
assert(isequal(le16(int16(-4096)), uint8([0 240])), ...
    'Negative Q4.12 encoding failed.');

disp('Q4.12 encoding test PASS');
% Offline matrix reference test
C_test = A_test * B_test;

assert(isequal(size(C_test), [4 4]), ...
    'Reference matrix multiplication failed.');

assert(all(isfinite(real(C_test(:)))) && ...
       all(isfinite(imag(C_test(:)))), ...
    'Reference result contains invalid values.');

disp('MATLAB reference matrix test PASS');
testSigned40();

    s=serialport(portName,115200,"DataBits",8,"Parity","none","StopBits",1,"Timeout",5);
    cleanup=onCleanup(@()delete(s)); %#ok<NASGU>
    flush(s);
   
rng(7);

numTests = 1;
errors = zeros(numTests,1);
passed = false(numTests,1);

for testNum = 1:numTests
    fprintf("\n========== TEST %d/%d ==========\n", testNum, numTests);

    % Generate a new random pair of complex 4x4 matrices
A = complex(randi([-8192,8192],4,4)/4096, ...
            randi([-8192,8192],4,4)/4096);

B = complex(randi([-8192,8192],4,4)/4096, ...
            randi([-8192,8192],4,4)/4096);

    req = makeRequest(A,B);
    write(s,req,"uint8");

    resp = read(s,263,"uint8");

    if numel(resp) ~= 263
        error("Test %d: Incomplete response (%d/263 bytes).", ...
              testNum,numel(resp));
    end

    if ~isequal(char(resp(1:4)),'GR4X')
        error("Test %d: Bad response header; check firmware/COM port.", ...
              testNum);
    end

    status = resp(5);
    payload = resp(6:261);

    got = uint16(resp(262)) + bitshift(uint16(resp(263)),8);
    want = crc16ccitt(resp(5:261));

    if got ~= want
        error("Test %d: Response CRC mismatch.",testNum);
    end

    if status ~= 0
        error("Test %d: Firmware status %u.",testNum,status);
    end

    words = typecast(uint8(payload),"uint32");

    [~,~,endian] = computer;
    if endian == 'B'
        words = swapbytes(words);
    end

    C = complex(zeros(4,4),zeros(4,4));

    for pe = 0:15
        w = words(pe*4+(1:4));
        rr = signed40(w(1),w(2));
        ii = signed40(w(3),w(4));

        C(floor(pe/4)+1,mod(pe,4)+1) = ...
            complex(double(rr)/4096,double(ii)/4096);
    end


ref = A*B;
rtlRef = rtlReference(A,B);

floatError = max(abs(C(:)-ref(:)));
rtlError = max(abs(C(:)-rtlRef(:)));

fprintf("Error vs floating-point MATLAB: %.9g\n",floatError);
fprintf("Error vs RTL-matched reference: %.9g\n",rtlError);

e = rtlError;
errors(testNum) = floatError;
passed(testNum) = e == 0;
    if e >= 1e-3
    D = C - ref;
    fprintf("Largest complex error: %.9g\n", e);
    fprintf("Maximum real-component error: %.9g\n", ...
            max(abs(real(D(:)))));
    fprintf("Maximum imag-component error: %.9g\n", ...
            max(abs(imag(D(:)))));
end

    fprintf("Maximum absolute error: %.9g\n",e);

    if passed(testNum)
    fprintf("TEST %d: PASS (FPGA matches RTL reference)\n",testNum);
else
    fprintf("TEST %d: FAIL (FPGA differs from RTL reference)\n",testNum);
    fprintf("RTL-reference error: %.9g\n",rtlError);
end
end

fprintf("\n========== FINAL SUMMARY ==========\n");
fprintf("Tests passed: %d/%d\n",sum(passed),numTests);
fprintf("Largest observed error: %.9g\n",max(errors));

if all(passed)
    fprintf("OVERALL PASS: All randomized tests passed.\n");
else
    error("OVERALL FAIL: One or more matrix tests failed.");
end

end

function req=makeRequest(A,B)
    if ~isequal(size(A),[4 4]) || ~isequal(size(B),[4 4]), error("A and B must be 4x4."); end
    p=zeros(1,128,"uint8"); k=1;
    for m=1:2
        if m==1, M=A; else, M=B; end
        for r=1:4
            for c=1:4
                rq=round(real(M(r,c))*4096); iq=round(imag(M(r,c))*4096);
                if rq < -32768 || rq > 32767 || iq < -32768 || iq > 32767
                    error("Input exceeds signed Q4.12 range [-8, 7.999755859375].");
                end
                p(k:k+1)=le16(int16(rq)); p(k+2:k+3)=le16(int16(iq)); k=k+4;
            end
        end
    end
    crc=crc16ccitt(p);
    req=[uint8('GM4X'),p,uint8(bitand(crc,255)),uint8(bitand(bitshift(crc,-8),255))];
end
function b=le16(v)
    u=typecast(v,"uint16");
    b=uint8([bitand(u,255),bitand(bitshift(u,-8),255)]);
end
function crc=crc16ccitt(data)
    crc=uint16(hex2dec('FFFF')); poly=uint16(hex2dec('1021'));
    for k=1:numel(data)
        crc=bitxor(crc,bitshift(uint16(data(k)),8));
        for b=1:8
            if bitand(crc,uint16(hex2dec('8000')))~=0
                crc=bitxor(bitshift(crc,1),poly);
            else
                crc=bitshift(crc,1);
            end
        end
    end
end
function v=signed40(lo,hi)
    raw=bitor(bitshift(uint64(bitand(hi,uint32(255))),32),uint64(lo));
    signBit=bitshift(uint64(1),39); mask39=signBit-uint64(1);
    if bitand(raw,signBit)~=0, v=int64(bitand(raw,mask39))-int64(signBit);
    else, v=int64(raw); end
end

function testSigned40()
    % Positive value: 123456
    assert(signed40(uint32(123456), uint32(0)) == 123456, ...
        'Positive 40-bit decode failed.');

    % Negative value: -123456 in 40-bit two's complement
    raw = bitand(bitshift(uint64(1),40) - uint64(123456), ...
                 bitshift(uint64(1),40)-1);

    lo = uint32(bitand(raw, uint64(4294967295)));
    hi = uint32(bitshift(raw,-32));

    assert(signed40(lo,hi) == -123456, ...
        'Negative 40-bit decode failed.');

    disp('Signed 40-bit decoder test PASS');
end

function C = rtlReference(A, B)
% Emulate the PE's Q4.12 Gauss arithmetic.
% Each input component is quantized to signed Q4.12.
% Products are combined before arithmetic shifting by 12 bits.

    SCALE = 4096;
    C = complex(zeros(4,4));

    % Convert inputs to the same signed integer representation
    % transmitted to the FPGA.
    Ar = int64(round(real(A) * SCALE));
    Ai = int64(round(imag(A) * SCALE));
    Br = int64(round(real(B) * SCALE));
    Bi = int64(round(imag(B) * SCALE));

    % Clamp to the signed 16-bit input range.
    vals = [Ar(:); Ai(:); Br(:); Bi(:)];
    if any(vals < -32768 | vals > 32767)
        error("Input is outside signed 16-bit Q4.12 range.");
    end

    for i = 1:4
        for j = 1:4
            accR = int64(0);
            accI = int64(0);

            for k = 1:4
                ar = Ar(i,k);
                ai = Ai(i,k);
                br = Br(k,j);
                bi = Bi(k,j);

                % Gauss three-multiply algorithm
                p1 = ar * br;
                p2 = ai * bi;
                p3 = (ar + ai) * (br + bi);

                % Match the RTL's arithmetic right shifts.
                realProduct = bitshift(p1 - p2, -12);
                imagProduct = bitshift(p3 - p1 - p2, -12);

                accR = accR + realProduct;
                accI = accI + imagProduct;
            end

            C(i,j) = complex(double(accR)/SCALE, ...
                             double(accI)/SCALE);
        end
    end
end

