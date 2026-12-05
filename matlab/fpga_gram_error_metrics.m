function metrics = fpga_gram_error_metrics(fpgaGram,referenceGram)
%FPGA_GRAM_ERROR_METRICS Compare an FPGA matrix with double precision.
if ~ismatrix(fpgaGram) || ~isequal(size(fpgaGram),size(referenceGram)) || isempty(referenceGram)
    error('fpga_gram_error_metrics:Dimensions','Matrices must be nonempty and equally sized.');
end
if any(~isfinite(real(fpgaGram(:)))) || any(~isfinite(imag(fpgaGram(:)))) || ...
        any(~isfinite(real(referenceGram(:)))) || any(~isfinite(imag(referenceGram(:))))
    error('fpga_gram_error_metrics:Nonfinite','Matrices must contain finite values.');
end
E=fpgaGram-referenceGram;
metrics.errorMatrix=E;
metrics.absoluteErrorMatrix=abs(E);
metrics.maxAbsoluteError=max(abs(E(:)));
den=norm(referenceGram,'fro');
if den<=1e-12, metrics.relativeFrobeniusError=NaN;
else, metrics.relativeFrobeniusError=norm(E,'fro')/den; end
metrics.referenceFrobeniusNorm=den;
end
