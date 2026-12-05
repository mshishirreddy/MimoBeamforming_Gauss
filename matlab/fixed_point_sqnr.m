function [sqnrDb, signalPower, quantizationNoisePower] = fixed_point_sqnr(x, xq)
%FIXED_POINT_SQNR SQNR from measured reference and quantization error power.
if numel(x)~=numel(xq)
    error('fixed_point_sqnr:Dimension','Reference and quantized arrays must have equal element counts.');
end
signalPower=sum(abs(x(:)).^2);
quantizationNoisePower=sum(abs(x(:)-xq(:)).^2);
if quantizationNoisePower==0
    if signalPower==0, sqnrDb=NaN; else, sqnrDb=Inf; end
elseif signalPower==0
    sqnrDb=-Inf;
else
    sqnrDb=10*log10(signalPower/quantizationNoisePower);
end
end
