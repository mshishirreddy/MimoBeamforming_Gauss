function Pb = conditional_qpsk_ber(gActual, gReceiver, N0)
%CONDITIONAL_QPSK_BER Exact QPSK BER for fixed channels and linear combiner.
% The receiver forms z=(gReceiver'*y)/||gReceiver||^2, where
% y=gActual*s+n and n~CN(0,N0 I). For a unit-energy QPSK symbol, the
% equalized noise component variance is N0/(2||gReceiver||^2). This form
% includes gain/phase mismatch when gReceiver differs from gActual.
gActual = gActual(:);
gReceiver = gReceiver(:);
if numel(gActual) ~= numel(gReceiver) || isempty(gActual)
    error('conditional_qpsk_ber:Dimension','Effective channel vectors must have equal nonzero length.');
end
if ~isscalar(N0) || N0 <= 0 || ~isfinite(N0)
    error('conditional_qpsk_ber:Noise','N0 must be a positive finite scalar.');
end
receiverEnergy = real(gReceiver'*gReceiver);
if receiverEnergy <= 0
    error('conditional_qpsk_ber:ZeroChannel','Receiver effective channel must be nonzero.');
end
alpha = (gReceiver'*gActual)/receiverEnergy;
sigma = sqrt(N0/(2*receiverEnergy));
Pb = 0.25*(erfc((real(alpha)+imag(alpha))/(2*sigma)) + ...
    erfc((real(alpha)-imag(alpha))/(2*sigma)));
Pb = min(1,max(0,real(Pb)));
end
