function results = beamforming_gain_evaluation(outputDir, cfg)
%BEAMFORMING_GAIN_EVALUATION Compare total Nr-branch effective-channel power.
if nargin<1, outputDir=''; end
if nargin<2 || isempty(cfg), cfg=struct(); end
cfg=mimo_default_config('gain',cfg);
oldRng=rng; rngCleanup=onCleanup(@()rng(oldRng));
rng(cfg.seed,'twister');
Nt=cfg.Nt; Nr=cfg.Nr;
[X,pilotNoiseVar]=make_orthogonal_pilots(Nt,cfg.pilotSNR_dB);
gPerfect=zeros(cfg.realizations,1);
gEstimated=zeros(cfg.realizations,1);
gEqualPhase=zeros(cfg.realizations,1);
for k=1:cfg.realizations
    H=rayleigh_channel(Nr,Nt);
    Np=sqrt(pilotNoiseVar/2)*(randn(Nr,Nt)+1i*randn(Nr,Nt));
    Hhat=ls_channel_estimate(H*X+Np,X);
    wPerfect=dominant_svd_beamformer(H);
    wEstimated=dominant_svd_beamformer(Hhat);
    wEqualPhase=ones(Nt,1)/sqrt(Nt);
    gPerfect(k)=norm(H*wPerfect)^2;
    gEstimated(k)=norm(H*wEstimated)^2;
    gEqualPhase(k)=norm(H*wEqualPhase)^2;
end
names={'PerfectCSI';'EstimatedCSI';'EqualPhaseBaseline'};
samples={gPerfect;gEstimated;gEqualPhase};
means=zeros(3,1); standardError=zeros(3,1); low=zeros(3,1); high=zeros(3,1);
for k=1:3
    means(k)=mean(samples{k});
    standardError(k)=std(samples{k},0)/sqrt(cfg.realizations);
    low(k)=means(k)-1.95996398454005*standardError(k);
    high(k)=means(k)+1.95996398454005*standardError(k);
end
results=table(names,repmat(cfg.realizations,3,1),means,standardError,low,high, ...
    means/Nr,10*log10(means/Nr), ...
    'VariableNames',{'Beamformer','ChannelSamples','MeanTotalGain','StandardError', ...
    'CI95Low_TotalGain','CI95High_TotalGain','MeanGainNormalizedByNr', ...
    'MeanNormalizedGain_dB'});
fprintf('\nBeamforming total-channel gain (normalized by Nr=%d):\n',Nr);
disp(results);
if ~isempty(outputDir)
    if ~exist(outputDir,'dir'), mkdir(outputDir); end
    writetable(results,fullfile(outputDir,'beamforming_gain.csv'));
    save(fullfile(outputDir,'beamforming_gain.mat'),'results','cfg', ...
        'gPerfect','gEstimated','gEqualPhase','pilotNoiseVar');
    f=figure('Visible','off','Color','w');
    bar(1:3,means/Nr); hold on;
    errorbar(1:3,means/Nr,1.95996398454005*standardError/Nr, ...
        'k.','LineWidth',1.2,'CapSize',10);
    set(gca,'XTick',1:3,'XTickLabel',{'Perfect CSI','Estimated CSI','Equal phase'});
    xtickangle(15); grid on;
    ylabel('Mean ||H w||^2 / N_r');
    title(sprintf('4x4 total beamforming gain (%d channel/pilot samples)',cfg.realizations));
    exportgraphics(f,fullfile(outputDir,'beamforming_gain.png'),'Resolution',180);
    close(f);
end
end
