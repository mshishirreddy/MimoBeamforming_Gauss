function reference = mimo_conditional_reference(outputDir, cfg)
%MIMO_CONDITIONAL_REFERENCE Monte Carlo average of exact conditional BERs.
% This is NOT a closed-form average over the fading distribution. It
% averages the exact fixed-channel QPSK error probabilities over a
% separately generated channel/pilot ensemble, and compares two independent
% halves as a convergence diagnostic.
if nargin < 1, outputDir = ''; end
if nargin < 2 || isempty(cfg), cfg = struct(); end
cfg = mimo_default_config('reference',cfg);
assert(mod(cfg.channels,2)==0 && cfg.channels >= 100, ...
    'Use an even channel count of at least 100 for split-half convergence checks.');

oldRng = rng;
rngCleanup = onCleanup(@() rng(oldRng));
rng(cfg.seed,'twister');

[X,pilotNoiseVar] = make_orthogonal_pilots(cfg.Nt,cfg.pilotSNR_dB);
Nt = cfg.Nt; Nr = cfg.Nr;
nSNR = numel(cfg.EbN0_dB);
condP = zeros(cfg.channels,nSNR);
condE = zeros(cfg.channels,nSNR);
for c = 1:cfg.channels
    H = (randn(Nr,Nt)+1i*randn(Nr,Nt))/sqrt(2);
    Np = sqrt(pilotNoiseVar/2)*(randn(Nr,Nt)+1i*randn(Nr,Nt));
    Hhat = ls_channel_estimate(H*X+Np,X);
    [~,~,V] = svd(H,'econ');
    [~,~,Vhat] = svd(Hhat,'econ');
    wP = V(:,1); wE = Vhat(:,1);
    gP = H*wP;
    gEactual = H*wE;
    gEestimated = Hhat*wE;
    for k = 1:nSNR
        N0 = 1/(2*10^(cfg.EbN0_dB(k)/10));
        condP(c,k) = conditional_qpsk_ber(gP,gP,N0);
        condE(c,k) = conditional_qpsk_ber(gEactual,gEestimated,N0);
    end
end

nHalf = cfg.channels/2;
meanP = mean(condP,1).'; meanE = mean(condE,1).';
seP = std(condP,0,1).'/sqrt(cfg.channels);
seE = std(condE,0,1).'/sqrt(cfg.channels);
halfP1 = mean(condP(1:nHalf,:),1).';
halfP2 = mean(condP(nHalf+1:end,:),1).';
halfE1 = mean(condE(1:nHalf,:),1).';
halfE2 = mean(condE(nHalf+1:end,:),1).';
splitSEP = sqrt(var(condP(1:nHalf,:),0,1).'/nHalf + ...
    var(condP(nHalf+1:end,:),0,1).'/nHalf);
splitSEE = sqrt(var(condE(1:nHalf,:),0,1).'/nHalf + ...
    var(condE(nHalf+1:end,:),0,1).'/nHalf);
splitZP = split_z(halfP1-halfP2,splitSEP);
splitZE = split_z(halfE1-halfE2,splitSEE);
convergedP = abs(splitZP) <= 5;
convergedE = abs(splitZE) <= 5;

reference = table(cfg.EbN0_dB(:),repmat(cfg.channels,nSNR,1), ...
    meanP,seP,max(0,meanP-1.96*seP),meanP+1.96*seP,splitZP,convergedP, ...
    meanE,seE,max(0,meanE-1.96*seE),meanE+1.96*seE,splitZE,convergedE, ...
    'VariableNames',{'EbN0_dB','ChannelSamples','PerfectConditionalMean', ...
    'PerfectMCSE','PerfectMC95Low','PerfectMC95High','PerfectSplitZ', ...
    'PerfectSplitConverged','EstimatedConditionalMean','EstimatedMCSE', ...
    'EstimatedMC95Low','EstimatedMC95High','EstimatedSplitZ', ...
    'EstimatedSplitConverged'});

fprintf('\nMIMO conditional reference: mean exact fixed-channel BER over %d independent H/pilot samples.\n',cfg.channels);
disp(reference);
if ~all(convergedP) || ~all(convergedE)
    warning('mimo_conditional_reference:SplitDisagreement', ...
        'At least one split-half difference exceeded 5 estimated standard errors.');
end

if ~isempty(outputDir)
    if ~exist(outputDir,'dir'), mkdir(outputDir); end
    writetable(reference,fullfile(outputDir,'mimo_conditional_reference.csv'));
    save(fullfile(outputDir,'mimo_conditional_reference.mat'),'reference','cfg');
    f = figure('Visible','off','Color','w'); hold on;
    idxP = meanP > 0; idxE = meanE > 0;
    hP = semilogy(cfg.EbN0_dB(idxP),meanP(idxP),'o--','LineWidth',1.3);
    hE = semilogy(cfg.EbN0_dB(idxE),meanE(idxE),'s--','LineWidth',1.3);
    set(gca,'YScale','log');
    grid on; xticks(cfg.EbN0_dB);
    xlabel('E_b/N_0 (dB)'); ylabel('Conditional BER averaged over sampled channel blocks');
    title(sprintf('Conditional QPSK reference, %d channel/pilot samples',cfg.channels));
    legend([hP hE],{'Perfect CSI conditional average','Estimated CSI conditional average'}, ...
        'Location','southwest');
    exportgraphics(f,fullfile(outputDir,'mimo_conditional_reference.png'),'Resolution',180);
    close(f);
end
end

function z = split_z(difference,standardError)
z = zeros(size(difference));
valid = standardError > 0;
z(valid) = difference(valid)./standardError(valid);
z(~valid & difference ~= 0) = Inf;
end
