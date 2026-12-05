function metrics = evm_metrics(referenceSymbols, receivedSymbols)
%EVM_METRICS RMS EVM before and after an explicitly reported scalar fit.
% Raw EVM uses the actual known transmitted symbols without gain/phase
% adjustment. Corrected EVM fits one complex scalar alpha to the whole
% evaluation vector, then evaluates received/alpha against the reference.
s = referenceSymbols(:);
z = receivedSymbols(:);
if isempty(s) || numel(s) ~= numel(z) || sum(abs(s).^2) == 0
    error('evm_metrics:Input','Reference and received vectors must match and reference energy be nonzero.');
end
referenceEnergy = sum(abs(s).^2);
metrics.rawRms = sqrt(sum(abs(z-s).^2)/referenceEnergy);
metrics.rawPercent = 100*metrics.rawRms;
metrics.rawdB = 20*log10(metrics.rawRms);
metrics.fittedGainPhase = (s'*z)/referenceEnergy;
if abs(metrics.fittedGainPhase) <= eps
    metrics.correctedRms = NaN;
else
    zCorrected = z/metrics.fittedGainPhase;
    metrics.correctedRms = sqrt(sum(abs(zCorrected-s).^2)/referenceEnergy);
end
metrics.correctedPercent = 100*metrics.correctedRms;
metrics.correcteddB = 20*log10(metrics.correctedRms);
end
