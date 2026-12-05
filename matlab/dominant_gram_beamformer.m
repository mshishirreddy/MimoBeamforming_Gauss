function [w, dominantGain] = dominant_gram_beamformer(G)
%DOMINANT_GRAM_BEAMFORMER Unit-norm dominant eigenvector of a Gram matrix.
%   G is H'*H (or an accelerator result representing that matrix). The
%   returned vector maximizes real(w'*G*w) subject to norm(w)=1.

if ~ismatrix(G) || isempty(G) || size(G,1) ~= size(G,2)
    error('dominant_gram_beamformer:Input', ...
        'G must be a nonempty square matrix.');
end
if any(~isfinite(real(G(:)))) || any(~isfinite(imag(G(:))))
    error('dominant_gram_beamformer:Nonfinite', ...
        'G must contain only finite values.');
end

hermitianError = norm(G-G','fro');
if hermitianError > 1e-10*max(1,norm(G,'fro'))
    error('dominant_gram_beamformer:NotHermitian', ...
        'G is not Hermitian within numerical tolerance (error %.6g).', ...
        hermitianError);
end

% Remove roundoff-level skew before eig. For FPGA inputs, the integer
% reference check is performed before this helper is called.
G = (G+G')/2;
[V,D] = eig(G);
eigenvalues = real(diag(D));
[dominantGain,index] = max(eigenvalues);
w = V(:,index);
w = w/norm(w);
end
