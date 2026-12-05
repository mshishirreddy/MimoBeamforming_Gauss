function [w, gain] = dominant_svd_beamformer(H)
%DOMINANT_SVD_BEAMFORMER Unit-norm dominant right singular vector of H.
if ~ismatrix(H) || isempty(H)
    error('dominant_svd_beamformer:Input','H must be a nonempty matrix.');
end
[~,~,V] = svd(H,'econ');
w = V(:,1);
w = w/norm(w);
gain = norm(H*w)^2;
end
