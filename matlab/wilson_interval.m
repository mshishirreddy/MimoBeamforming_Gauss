function [lower, upper] = wilson_interval(errors, trials, confidence)
%WILSON_INTERVAL Two-sided Wilson score confidence interval for a proportion.
% Base-MATLAB implementation with the 95% case used by this project.
if nargin < 3 || isempty(confidence), confidence = 0.95; end
if any(errors(:) < 0) || any(trials(:) < 0) || any(errors(:) > trials(:))
    error('wilson_interval:InvalidCounts','Require 0 <= errors <= trials.');
end
if abs(confidence-0.95) > 10*eps
    error('wilson_interval:Confidence','This base-MATLAB helper currently supports 95%% confidence.');
end
z = 1.95996398454005;
lower = nan(size(trials));
upper = nan(size(trials));
valid = trials > 0;
n = trials(valid);
p = errors(valid)./n;
den = 1 + z^2./n;
center = (p + z^2./(2*n))./den;
half = z.*sqrt(p.*(1-p)./n + z^2./(4*n.^2))./den;
lower(valid) = max(0,center-half);
upper(valid) = min(1,center+half);
end
