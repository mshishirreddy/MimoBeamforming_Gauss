function [C, transactionSeconds, timing] = fpga_gram_hil(A,B,link)
%FPGA_GRAM_HIL Send one 4x4 Q4.12 matrix product over the existing GM4X link.
%   link is an open MATLAB serialport object, or a function handle used by
%   deterministic tests to exchange one request packet for one response.
%   The optional third output separates host-side request preparation,
%   serial write/read calls, response validation/decoding, and total time.

if nargin ~= 3 || isempty(link)
    error('fpga_gram_hil:LinkRequired', ...
        'Supply an open serialport object or a request/response function handle.');
end
if ~isequal(size(A),[4 4]) || ~isequal(size(B),[4 4])
    error('fpga_gram_hil:Dimensions','A and B must both be 4x4 matrices.');
end
if any(~isfinite(real(A(:)))) || any(~isfinite(imag(A(:)))) || ...
        any(~isfinite(real(B(:)))) || any(~isfinite(imag(B(:))))
    error('fpga_gram_hil:Nonfinite','A and B must contain only finite values.');
end

transactionClock = tic;
requestClock = tic;
payload = zeros(1,128,'uint8');
offset = 1;
matrices = {A,B};
for matrixIndex = 1:2
    M = matrices{matrixIndex};
    % The firmware expects each matrix in row-major element order.
    for row = 1:4
        for col = 1:4
            realQ = round(real(M(row,col))*4096);
            imagQ = round(imag(M(row,col))*4096);
            if realQ < -32768 || realQ > 32767 || ...
                    imagQ < -32768 || imagQ > 32767
                error('fpga_gram_hil:InputRange', ...
                    'Input (%d,%d) of matrix %d exceeds signed Q4.12 range.', ...
                    row,col,matrixIndex);
            end
            payload(offset:offset+1) = pack_int16_le(int16(realQ));
            payload(offset+2:offset+3) = pack_int16_le(int16(imagQ));
            offset = offset+4;
        end
    end
end

requestCrc = crc16ccitt(payload);
request = [uint8('GM4X'),payload,pack_uint16_le(requestCrc)];
if numel(request) ~= 134
    error('fpga_gram_hil:InternalPacketSize','The GM4X request must be 134 bytes.');
end
requestPreparationSeconds = toc(requestClock);

serialWriteCallSeconds = NaN;
blockingResponseReadSeconds = NaN;
mockExchangeSeconds = NaN;
uartBaudRate = NaN;
if isa(link,'function_handle')
    mockClock = tic;
    response = link(request);
    mockExchangeSeconds = toc(mockClock);
else
    if isprop(link,'BaudRate')
        uartBaudRate = double(link.BaudRate);
    end
    writeClock = tic;
    write(link,request,'uint8');
    serialWriteCallSeconds = toc(writeClock);
    readClock = tic;
    response = read(link,263,'uint8');
    blockingResponseReadSeconds = toc(readClock);
end
decodeClock = tic;
response = reshape(uint8(response),1,[]);
if numel(response) ~= 263
    error('fpga_gram_hil:ResponseLength', ...
        'Expected 263 response bytes, received %d.',numel(response));
end
if ~isequal(response(1:4),uint8('GR4X'))
    error('fpga_gram_hil:ResponseHeader', ...
        'Response header is not GR4X; verify the firmware and COM port.');
end

responseCrc = unpack_uint16_le(response(262:263));
computedCrc = crc16ccitt(response(5:261));
if responseCrc ~= computedCrc
    error('fpga_gram_hil:ResponseCRC','Response CRC mismatch.');
end
if response(5) ~= 0
    error('fpga_gram_hil:FirmwareStatus', ...
        'Firmware returned nonzero status %u.',response(5));
end

resultBytes = response(6:261);
C = complex(zeros(4,4),zeros(4,4));
for pe = 0:15
    first = pe*16+1;
    realLow = unpack_uint32_le(resultBytes(first:first+3));
    realHigh = unpack_uint32_le(resultBytes(first+4:first+7));
    imagLow = unpack_uint32_le(resultBytes(first+8:first+11));
    imagHigh = unpack_uint32_le(resultBytes(first+12:first+15));
    realValue = signed40(realLow,realHigh);
    imagValue = signed40(imagLow,imagHigh);
    row = floor(pe/4)+1;
    col = mod(pe,4)+1;
    C(row,col) = complex(double(realValue)/4096,double(imagValue)/4096);
end
responseValidationDecodeSeconds = toc(decodeClock);
transactionSeconds = toc(transactionClock);
estimatedMinimumUartWireSeconds = NaN;
if isfinite(uartBaudRate) && uartBaudRate > 0
    % 8N1 sends one start bit, eight data bits, and one stop bit per byte.
    estimatedMinimumUartWireSeconds = (134+263)*10/uartBaudRate;
end
if isa(link,'function_handle')
    transportKind = 'mock';
else
    transportKind = 'serial';
end
timing = struct( ...
    'transportKind',transportKind, ...
    'requestBytes',134, ...
    'responseBytes',263, ...
    'requestPayloadBytes',128, ...
    'responseResultPayloadBytes',256, ...
    'protocolOverheadBytes',13, ...
    'requestPreparationSeconds',requestPreparationSeconds, ...
    'serialWriteCallSeconds',serialWriteCallSeconds, ...
    'blockingResponseReadSeconds',blockingResponseReadSeconds, ...
    'responseValidationDecodeSeconds',responseValidationDecodeSeconds, ...
    'mockExchangeSeconds',mockExchangeSeconds, ...
    'estimatedMinimumUartWireSeconds',estimatedMinimumUartWireSeconds, ...
    'uartBaudRate',uartBaudRate, ...
    'endToEndTransactionSeconds',transactionSeconds);
end

function bytes = pack_int16_le(value)
raw = typecast(value,'uint16');
bytes = uint8([bitand(raw,uint16(255)),bitand(bitshift(raw,-8),uint16(255))]);
end

function bytes = pack_uint16_le(value)
bytes = uint8([bitand(value,uint16(255)),bitand(bitshift(value,-8),uint16(255))]);
end

function value = unpack_uint16_le(bytes)
value = bitor(uint16(bytes(1)),bitshift(uint16(bytes(2)),8));
end

function value = unpack_uint32_le(bytes)
value = uint32(bytes(1));
for k = 2:4
    value = bitor(value,bitshift(uint32(bytes(k)),8*(k-1)));
end
end

function value = signed40(lowWord,highWord)
raw = bitor(uint64(lowWord),bitshift(uint64(bitand(highWord,uint32(255))),32));
signBit = bitshift(uint64(1),39);
if bitand(raw,signBit) ~= 0
    value = int64(bitand(raw,signBit-1))-int64(signBit);
else
    value = int64(raw);
end
end

function crc = crc16ccitt(data)
crc = uint16(hex2dec('FFFF'));
poly = uint16(hex2dec('1021'));
for k = 1:numel(data)
    crc = bitxor(crc,bitshift(uint16(data(k)),8));
    for bitIndex = 1:8
        if bitand(crc,uint16(hex2dec('8000'))) ~= 0
            crc = bitxor(bitshift(crc,1),poly);
        else
            crc = bitshift(crc,1);
        end
    end
end
end
