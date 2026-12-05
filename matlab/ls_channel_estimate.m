function Hhat = ls_channel_estimate(Yp, X)
%LS_CHANNEL_ESTIMATE Least-squares estimate from Yp=H*X+Np.
if ~ismatrix(Yp) || ~ismatrix(X) || size(Yp,2) ~= size(X,2)
    error('ls_channel_estimate:Dimension','Yp and X must have equal pilot-column counts.');
end
gram = X*X';
if rcond(gram) < eps
    error('ls_channel_estimate:Rank','Pilot Gram matrix is rank deficient.');
end
Hhat = (Yp*X')/gram;
end
