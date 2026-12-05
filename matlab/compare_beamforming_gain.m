function comparison = compare_beamforming_gain(H,wReference,wFpga)
%COMPARE_BEAMFORMING_GAIN Evaluate both unit-norm beamformers on the same H.
if ~ismatrix(H) || size(H,2)~=numel(wReference) || numel(wReference)~=numel(wFpga)
    error('compare_beamforming_gain:Dimensions','H and beamforming vectors have incompatible dimensions.');
end
comparison.referenceGain=norm(H*wReference(:))^2;
comparison.fpgaGain=norm(H*wFpga(:))^2;
if comparison.referenceGain<=eps || comparison.fpgaGain<=eps
    comparison.difference_dB=NaN;
else
    comparison.difference_dB=10*log10(comparison.fpgaGain/comparison.referenceGain);
end
end
