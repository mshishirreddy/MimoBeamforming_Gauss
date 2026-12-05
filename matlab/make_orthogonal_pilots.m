function [X, pilotNoiseVar] = make_orthogonal_pilots(Nt, pilotSNR_dB)
%MAKE_ORTHOGONAL_PILOTS Orthogonal pilots and fixed ensemble noise power.
% X=sqrt(Nt)*I gives X*X'=Nt*I and E|H*X|^2=Nt per received sample for
% iid H entries CN(0,1). Pilot SNR is defined per received pilot sample.
if ~isscalar(Nt) || Nt < 1 || Nt ~= floor(Nt) || ~isscalar(pilotSNR_dB)
    error('make_orthogonal_pilots:Input','Nt must be a positive integer and SNR a scalar.');
end
X = sqrt(Nt)*eye(Nt);
pilotRho = 10^(pilotSNR_dB/10);
pilotNoiseVar = Nt/pilotRho;
end
