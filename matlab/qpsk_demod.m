function bits = qpsk_demod(symbols)
%QPSK_DEMOD Hard-decision demodulator matching qpsk_mod.
if ~isvector(symbols) && ~isempty(symbols)
    error('qpsk_demod:InputShape','Input symbols must be a vector.');
end
symbols = symbols(:);
bits = zeros(2*numel(symbols),1);
bits(1:2:end) = real(symbols) < 0;
bits(2:2:end) = imag(symbols) < 0;
end
