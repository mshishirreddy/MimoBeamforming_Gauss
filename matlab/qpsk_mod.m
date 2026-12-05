function symbols = qpsk_mod(bits)
%QPSK_MOD Gray-coded, unit-energy QPSK: 00,01,10,11 map by I/Q signs.
% The first bit controls the in-phase sign and the second controls
% quadrature: s=((1-2*bI)+1i*(1-2*bQ))/sqrt(2).
if ~isvector(bits) && ~isempty(bits)
    error('qpsk_mod:InputShape','Input bits must be a vector.');
end
bits = double(bits(:));
if mod(numel(bits),2) ~= 0
    error('qpsk_mod:OddBitCount','QPSK requires an even number of bits.');
end
if any(bits ~= 0 & bits ~= 1)
    error('qpsk_mod:InvalidBit','Input values must be 0 or 1.');
end
pairs = reshape(bits,2,[]).';
symbols = ((1-2*pairs(:,1)) + 1i*(1-2*pairs(:,2)))/sqrt(2);
end
