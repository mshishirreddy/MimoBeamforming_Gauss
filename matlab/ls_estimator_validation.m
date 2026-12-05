function results = ls_estimator_validation(outputDir, cfg)
%LS_ESTIMATOR_VALIDATION Validate orthogonal-pilot LS MIMO estimation.
% X=sqrt(Nt)*I gives X*X'=Nt*I and total pilot energy Nt^2. The SNR
% convention is per received pilot sample: ensemble E|H*X|^2=Nt, so
% E|Np|^2=Nt/rhoPilot. The LS coefficient error variance is then
% (Nt/rhoPilot)/Nt=1/rhoPilot, and expected pooled NMSE is 1/rhoPilot.
if nargin < 1, outputDir = ''; end
if nargin < 2 || isempty(cfg), cfg = struct(); end
cfg = mimo_default_config('ls',cfg);
assert(cfg.Nt > 0 && cfg.Nr > 0 && cfg.realizations > 1, ...
    'Dimensions and realization count must be positive.');

oldRng = rng;
rngCleanup = onCleanup(@() rng(oldRng));
rng(cfg.seed,'twister');

Nt = cfg.Nt;
Nr = cfg.Nr;
X = sqrt(Nt)*eye(Nt);
pilotGram = X*X';
assert(norm(pilotGram-Nt*eye(Nt),'fro') < 1e-12, ...
    'Orthogonal pilot Gram matrix check failed.');
totalPilotEnergy = sum(abs(X(:)).^2);
Hsamples = (randn(Nr,Nt,cfg.realizations) + ...
    1i*randn(Nr,Nt,cfg.realizations))/sqrt(2);
unitNoise = (randn(Nr,Nt,cfg.realizations) + ...
    1i*randn(Nr,Nt,cfg.realizations))/sqrt(2);

nSNR = numel(cfg.pilotSNR_dB);
measuredNMSE = zeros(nSNR,1);
expectedNMSE = 10.^(-cfg.pilotSNR_dB(:)/10);
for k = 1:nSNR
    rhoPilot = 10^(cfg.pilotSNR_dB(k)/10);
    pilotNoiseVar = Nt/rhoPilot;
    signalEnergy = 0;
    errorEnergy = 0;
    for r = 1:cfg.realizations
        H = Hsamples(:,:,r);
        Np = sqrt(pilotNoiseVar)*unitNoise(:,:,r);
        Yp = H*X + Np;
        Hhat = (Yp*X')/pilotGram;
        signalEnergy = signalEnergy + sum(abs(H(:)).^2);
        errorEnergy = errorEnergy + sum(abs(H(:)-Hhat(:)).^2);
    end
    measuredNMSE(k) = errorEnergy/signalEnergy;
end

results = table(cfg.pilotSNR_dB(:),repmat(cfg.realizations,nSNR,1), ...
    expectedNMSE,measuredNMSE,10*log10(expectedNMSE), ...
    10*log10(measuredNMSE), ...
    'VariableNames',{'PilotSNR_dB','Realizations','ExpectedNMSE', ...
    'MeasuredPooledNMSE','ExpectedNMSE_dB','MeasuredNMSE_dB'});
fprintf('\nLS estimator validation (pooled over %d channel matrices):\n',cfg.realizations);
disp(results);

% Preserve a concrete, reproducible 20 dB (or nearest configured) example.
[~,exampleIdx] = min(abs(cfg.pilotSNR_dB-20));
exampleRho = 10^(cfg.pilotSNR_dB(exampleIdx)/10);
exampleH = Hsamples(:,:,1);
exampleNoise = sqrt(Nt/exampleRho)*unitNoise(:,:,1);
exampleYp = exampleH*X + exampleNoise;
exampleHhat = (exampleYp*X')/pilotGram;
exampleNMSE = sum(abs(exampleH(:)-exampleHhat(:)).^2)/sum(abs(exampleH(:)).^2);

if ~isempty(outputDir)
    if ~exist(outputDir,'dir'), mkdir(outputDir); end
    writetable(results,fullfile(outputDir,'ls_estimator_nmse.csv'));
    save(fullfile(outputDir,'ls_estimator_nmse.mat'),'results','cfg','X', ...
        'totalPilotEnergy','exampleH','exampleHhat','exampleNMSE');
    f = figure('Visible','off','Color','w');
    semilogy(cfg.pilotSNR_dB,expectedNMSE,'k--o','LineWidth',1.5); hold on;
    semilogy(cfg.pilotSNR_dB,measuredNMSE,'b-s','LineWidth',1.5);
    set(gca,'YScale','log');
    grid on; xlabel('Pilot SNR per received pilot sample (dB)');
    ylabel('Pooled channel-estimation NMSE');
    title(sprintf('Orthogonal-pilot LS estimator, %d realizations',cfg.realizations));
    legend('Expected 1/\rho_{pilot}','Measured pooled NMSE','Location','southwest');
    exportgraphics(f,fullfile(outputDir,'ls_estimator_nmse.png'),'Resolution',180);
    close(f);

    f = figure('Visible','off','Color','w');
    tiledlayout(1,2);
    nexttile; imagesc(abs(exampleH)); axis image; colorbar;
    title('|H| actual'); xlabel('Transmit antenna'); ylabel('Receive antenna');
    nexttile; imagesc(abs(exampleHhat)); axis image; colorbar;
    title('|Hhat| estimate'); xlabel('Transmit antenna'); ylabel('Receive antenna');
    sgtitle(sprintf('LS example at %g dB pilot SNR; NMSE %.4g', ...
        cfg.pilotSNR_dB(exampleIdx),exampleNMSE));
    exportgraphics(f,fullfile(outputDir,'ls_estimator_example.png'),'Resolution',180);
    close(f);
end
end
