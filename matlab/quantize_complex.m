function [xq, stats] = quantize_complex(x, format)
%QUANTIZE_COMPLEX Saturating signed fixed-point quantizer for complex data.
% Components are rounded independently with MATLAB ROUND (ties away from
% zero). Q4.12 means 16 total bits and 12 fractional bits, range
% [-8, 7.999755859375], and step 2^-12.
if nargin < 2 || isempty(format), format = struct(); end
if ~isfield(format,'totalBits'), format.totalBits=16; end
if ~isfield(format,'fractionalBits'), format.fractionalBits=12; end
if ~isfield(format,'overflowMode'), format.overflowMode='saturate'; end
W=format.totalBits; F=format.fractionalBits;
if ~isscalar(W) || ~isscalar(F) || W<2 || W~=floor(W) || ...
        F<0 || F>=W || F~=floor(F)
    error('quantize_complex:Format','Require integer totalBits>=2 and 0<=fractionalBits<totalBits.');
end
scale=2^F; qmin=-2^(W-1); qmax=2^(W-1)-1;
re=real(x)*scale; im=imag(x)*scale;
reRounded=round(re); imRounded=round(im);
switch lower(format.overflowMode)
    case 'saturate'
        reCode=min(max(reRounded,qmin),qmax);
        imCode=min(max(imRounded,qmin),qmax);
    case 'wrap'
        modulus=2^W;
        reCode=mod(reRounded-qmin,modulus)+qmin;
        imCode=mod(imRounded-qmin,modulus)+qmin;
    otherwise
        error('quantize_complex:OverflowMode','overflowMode must be saturate or wrap.');
end
xq=complex(reCode,imCode)/scale;
stats.totalBits=W; stats.fractionalBits=F; stats.step=1/scale;
stats.minimum=qmin/scale; stats.maximum=qmax/scale;
stats.rounding='nearest ties away from zero';
stats.overflowMode=lower(format.overflowMode);
reSaturated=reRounded<qmin | reRounded>qmax;
imSaturated=imRounded<qmin | imRounded>qmax;
stats.saturationCount=sum(reSaturated(:))+sum(imSaturated(:));
stats.error=xq-x;
stats.maxAbsError=max([0;abs(stats.error(:))]);
stats.signalPower=sum(abs(x(:)).^2);
stats.quantizationNoisePower=sum(abs(stats.error(:)).^2);
if stats.quantizationNoisePower==0
    if stats.signalPower==0, stats.sqnrDb=NaN; else, stats.sqnrDb=Inf; end
else
    stats.sqnrDb=10*log10(stats.signalPower/stats.quantizationNoisePower);
end
end
