function [results, evmResults, pairingAudit] = fixed_point_mimo_evaluation(outputDir,cfg,baseline)
%FIXED_POINT_MIMO_EVALUATION Isolated Q4.12-boundary MIMO comparison.
% Both branches use the same physical channel, pilot observation, source bits,
% and per-case data noise. Quantization is limited to selected digital
% boundaries; physical propagation always uses the unquantized channel H.
% All arithmetic between quantization boundaries remains MATLAB double, so
% this is not a bit-accurate reproduction of a particular FPGA datapath.
if nargin<1, outputDir=''; end
if nargin<2 || isempty(cfg), cfg=struct(); end
if nargin<3, baseline=[]; end
cfg=mimo_default_config('fixed',cfg);
assert(strcmpi(cfg.fixedPoint.overflowMode,'saturate') || ...
    strcmpi(cfg.fixedPoint.overflowMode,'wrap'), 'Unsupported overflow mode.');
reuseBaseline = ~isempty(baseline);
if reuseBaseline
    requiredBaselineFields = {'BitsPerfectCSI','ErrorsPerfectCSI', ...
        'ErrorsEstimatedCSI'};
    assert(istable(baseline) && ...
        all(ismember(requiredBaselineFields,baseline.Properties.VariableNames)) && ...
        numel(baseline.BitsPerfectCSI)==numel(cfg.EbN0_dB) && ...
        numel(baseline.ErrorsPerfectCSI)==numel(cfg.EbN0_dB) && ...
        numel(baseline.ErrorsEstimatedCSI)==numel(cfg.EbN0_dB), ...
        'Baseline tables do not match the fixed-point SNR configuration.');
end
oldRng=rng; rngCleanup=onCleanup(@()rng(oldRng));
% Use the same seed and random draw order as mimo_beamforming_main so both
% branches see identical channels, pilots, bits, and independent AWGN.
rng(cfg.seeds.mimo,'twister');
loc=cfg.fixedPoint.quantizeLocations;
fmt=cfg.fixedPoint;
Nt=cfg.Nt; Nr=cfg.Nr;
[X,pilotNoiseVar]=make_orthogonal_pilots(Nt,cfg.pilotSNR_dB);
nSNR=numel(cfg.EbN0_dB);
errorsP=zeros(nSNR,1); errorsE=zeros(nSNR,1); bits=zeros(nSNR,1);
floatErrorsP=zeros(nSNR,1); floatErrorsE=zeros(nSNR,1);
satSymbol=zeros(nSNR,1); satPerfectInput=zeros(nSNR,1); satEstimate=zeros(nSNR,1);
satBeamformer=zeros(nSNR,1); satEffective=zeros(nSNR,1);
satReceived=zeros(nSNR,1); satEqualized=zeros(nSNR,1);
maxQuantError=zeros(nSNR,1);
evmRawEnergyP=zeros(nSNR,1); evmRawEnergyE=zeros(nSNR,1);
evmCorrEnergyP=zeros(nSNR,1); evmCorrEnergyE=zeros(nSNR,1);
refEnergy=zeros(nSNR,1);

for kSNR=1:nSNR
    N0=1/(2*10^(cfg.EbN0_dB(kSNR)/10));
    nErrP=0; nErrE=0; fErrP=0; fErrE=0; nBits=0;
    stopAtBits=cfg.maxBits;
    if reuseBaseline
        stopAtBits=baseline.BitsPerfectCSI(kSNR);
        assert(stopAtBits>0 && stopAtBits<=cfg.maxBits && mod(stopAtBits,2)==0, ...
            'Baseline has an invalid bit count for SNR index %d.',kSNR);
    end
    
    while nBits<stopAtBits && (reuseBaseline || ...
            fErrP<cfg.targetErrors || fErrE<cfg.targetErrors)
        thisBits=min(cfg.frameBits,stopAtBits-nBits); thisBits=thisBits-mod(thisBits,2);
        if thisBits<=0, break; end
        nSym=thisBits/2;
        % Preserve exactly the floating model's draw sequence.
        H=(randn(Nr,Nt)+1i*randn(Nr,Nt))/sqrt(2);
        Np=sqrt(pilotNoiseVar/2)*(randn(Nr,Nt)+1i*randn(Nr,Nt));
        Yp=H*X+Np;
        Hhat=ls_channel_estimate(Yp,X);
        if ~reuseBaseline
            wP=dominant_svd_beamformer(H); wE=dominant_svd_beamformer(Hhat);
            gP=H*wP; gEactual=H*wE; gEestimated=Hhat*wE;
        end
        txBits=randi([0 1],thisBits,1); symbols=qpsk_mod(txBits);
        noiseP=sqrt(N0/2)*(randn(Nr,nSym)+1i*randn(Nr,nSym));
        noiseE=sqrt(N0/2)*(randn(Nr,nSym)+1i*randn(Nr,nSym));
        if ~reuseBaseline
            yP=gP*symbols.'+noiseP; yE=gEactual*symbols.'+noiseE;
            zP=linear_equalize(gP,yP); zE=linear_equalize(gEestimated,yE);
            floatRxP=qpsk_demod(zP(:)); floatRxE=qpsk_demod(zE(:));
            fErrP=fErrP+sum(floatRxP~=txBits); fErrE=fErrE+sum(floatRxE~=txBits);
        end

        [Hq,satTemp,errTemp]=quant_if(H,loc.perfectChannelInput,fmt, ...
            satPerfectInput(kSNR),maxQuantError(kSNR));
        satPerfectInput(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        Hdigital=H; if loc.perfectChannelInput, Hdigital=Hq; end
        % Estimate from the exact pilot observation shared with the float
        % branch; quantize only the resulting digital LS estimate.
        HhatFixed=Hhat;
        [HhatFixed,satTemp,errTemp]=quant_if(HhatFixed,loc.channelEstimate,fmt, ...
            satEstimate(kSNR),maxQuantError(kSNR));
        satEstimate(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        [wPf,satTemp,errTemp]=quant_if(dominant_svd_beamformer(Hdigital), ...
            loc.beamformer,fmt,satBeamformer(kSNR),maxQuantError(kSNR));
        satBeamformer(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        [wEf,satTemp,errTemp]=quant_if(dominant_svd_beamformer(HhatFixed), ...
            loc.beamformer,fmt,satBeamformer(kSNR),maxQuantError(kSNR));
        satBeamformer(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        % These quantized channels are receiver-side digital quantities.
        % Physical signals below still pass through the full-precision H.
        gPf=H*wPf; gEef=HhatFixed*wEf;
        [gPf,satTemp,errTemp]=quant_if(gPf,loc.effectiveChannel,fmt, ...
            satEffective(kSNR),maxQuantError(kSNR));
        satEffective(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        [gEef,satTemp,errTemp]=quant_if(gEef,loc.effectiveChannel,fmt, ...
            satEffective(kSNR),maxQuantError(kSNR));
        satEffective(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        [symbolsQ,satTemp,errTemp]=quant_if(symbols,loc.symbols,fmt, ...
            satSymbol(kSNR),maxQuantError(kSNR));
        satSymbol(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        yPf=(H*wPf)*symbolsQ.'+noiseP;
        yEf=(H*wEf)*symbolsQ.'+noiseE;
        [yPf,satTemp,errTemp]=quant_if(yPf,loc.receivedSamples,fmt, ...
            satReceived(kSNR),maxQuantError(kSNR));
        satReceived(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        [yEf,satTemp,errTemp]=quant_if(yEf,loc.receivedSamples,fmt, ...
            satReceived(kSNR),maxQuantError(kSNR));
        satReceived(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        zPf=linear_equalize(gPf,yPf); zEf=linear_equalize(gEef,yEf);
        [zPf,satTemp,errTemp]=quant_if(zPf,loc.equalizedSymbols,fmt, ...
            satEqualized(kSNR),maxQuantError(kSNR));
        satEqualized(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        [zEf,satTemp,errTemp]=quant_if(zEf,loc.equalizedSymbols,fmt, ...
            satEqualized(kSNR),maxQuantError(kSNR));
        satEqualized(kSNR)=satTemp; maxQuantError(kSNR)=errTemp;
        nErrP=nErrP+sum(qpsk_demod(zPf(:))~=txBits);
        nErrE=nErrE+sum(qpsk_demod(zEf(:))~=txBits);
        frameReferenceEnergy=sum(abs(symbols).^2);
        refEnergy(kSNR)=refEnergy(kSNR)+frameReferenceEnergy;
        evmP=evm_metrics(symbols,zPf); evmE=evm_metrics(symbols,zEf);
        evmRawEnergyP(kSNR)=evmRawEnergyP(kSNR)+evmP.rawRms^2*frameReferenceEnergy;
        evmRawEnergyE(kSNR)=evmRawEnergyE(kSNR)+evmE.rawRms^2*frameReferenceEnergy;
        evmCorrEnergyP(kSNR)=evmCorrEnergyP(kSNR)+ ...
            evmP.correctedRms^2*frameReferenceEnergy;
        evmCorrEnergyE(kSNR)=evmCorrEnergyE(kSNR)+ ...
            evmE.correctedRms^2*frameReferenceEnergy;
        nBits=nBits+thisBits;
    end
    errorsP(kSNR)=nErrP; errorsE(kSNR)=nErrE;
    if reuseBaseline
        assert(nBits==stopAtBits, ...
            'Seeded fixed-point replay consumed %d bits; baseline records %d.', ...
            nBits,stopAtBits);
        floatErrorsP(kSNR)=baseline.ErrorsPerfectCSI(kSNR);
        floatErrorsE(kSNR)=baseline.ErrorsEstimatedCSI(kSNR);
    else
        floatErrorsP(kSNR)=fErrP; floatErrorsE(kSNR)=fErrE;
    end
    bits(kSNR)=nBits;
    fprintf('Fixed %s Eb/N0=%2d dB | Float P/E %d/%d, Q%d.%d P/E %d/%d over %d bits\n', ...
        fmt.overflowMode,cfg.EbN0_dB(kSNR),floatErrorsP(kSNR),floatErrorsE(kSNR), ...
        fmt.totalBits-fmt.fractionalBits,fmt.fractionalBits,nErrP,nErrE,nBits);
end

floatBerP=floatErrorsP./bits; floatBerE=floatErrorsE./bits;
fixedBerP=errorsP./bits; fixedBerE=errorsE./bits;
[floatLowP,floatHighP]=wilson_interval(floatErrorsP,bits,0.95);
[floatLowE,floatHighE]=wilson_interval(floatErrorsE,bits,0.95);
[fixedLowP,fixedHighP]=wilson_interval(errorsP,bits,0.95);
[fixedLowE,fixedHighE]=wilson_interval(errorsE,bits,0.95);
results=table(cfg.EbN0_dB(:),bits,floatErrorsP,floatBerP,floatLowP,floatHighP, ...
    floatErrorsE,floatBerE,floatLowE,floatHighE,errorsP,fixedBerP,fixedLowP,fixedHighP, ...
    errorsE,fixedBerE,fixedLowE,fixedHighE,satSymbol,satPerfectInput,satEstimate, ...
    satBeamformer,satEffective,satReceived,satEqualized,maxQuantError, ...
    'VariableNames',{'EbN0_dB','Bits','FloatErrorsPerfectCSI','FloatBER_PerfectCSI', ...
    'FloatWilson95Low_PerfectCSI','FloatWilson95High_PerfectCSI', ...
    'FloatErrorsEstimatedCSI','FloatBER_EstimatedCSI','FloatWilson95Low_EstimatedCSI', ...
    'FloatWilson95High_EstimatedCSI','FixedErrorsPerfectCSI','FixedBER_PerfectCSI', ...
    'FixedWilson95Low_PerfectCSI','FixedWilson95High_PerfectCSI', ...
    'FixedErrorsEstimatedCSI','FixedBER_EstimatedCSI','FixedWilson95Low_EstimatedCSI', ...
    'FixedWilson95High_EstimatedCSI','Saturations_Symbols','Saturations_PerfectChannelInput', ...
    'Saturations_ChannelEstimate','Saturations_Beamformer','Saturations_EffectiveChannel', ...
    'Saturations_ReceivedSamples','Saturations_EqualizedSymbols','MaxQuantizationError'});
if reuseBaseline
    assert(isequal(floatErrorsP,baseline.ErrorsPerfectCSI) && ...
        isequal(floatErrorsE,baseline.ErrorsEstimatedCSI) && ...
        isequal(bits,baseline.BitsPerfectCSI), ...
        'Common-random-number float branch did not reproduce the baseline counts.');
end
rawP=sqrt(evmRawEnergyP./refEnergy); rawE=sqrt(evmRawEnergyE./refEnergy);
corrP=sqrt(evmCorrEnergyP./refEnergy); corrE=sqrt(evmCorrEnergyE./refEnergy);
evmResults=table(cfg.EbN0_dB(:),rawP,100*rawP,corrP,100*corrP, ...
    rawE,100*rawE,corrE,100*corrE, ...
    'VariableNames',{'EbN0_dB','RawEVM_PerfectCSI','RawEVMPercent_PerfectCSI', ...
    'CorrectedEVM_PerfectCSI','CorrectedEVMPercent_PerfectCSI', ...
    'RawEVM_EstimatedCSI','RawEVMPercent_EstimatedCSI', ...
    'CorrectedEVM_EstimatedCSI','CorrectedEVMPercent_EstimatedCSI'});
boundaryNames={'symbols';'perfectChannelInput';'channelEstimate';'beamformer'; ...
    'effectiveChannel';'receivedSamples';'equalizedSymbols'};
boundaryRoles={ ...
    'QPSK symbols generated from the shared transmitted bits'; ...
    'Digital channel matrix supplied to the perfect-CSI SVD; never propagation'; ...
    'LS estimate derived from the shared pilot observation'; ...
    'SVD transmit beamformer'; ...
    'Digital effective channel used by the receiver'; ...
    'Physical H propagation plus the shared per-case AWGN, before equalization'; ...
    'Equalizer output before hard decisions'};
boundaryEnabled=false(numel(boundaryNames),1);
for k=1:numel(boundaryNames)
    boundaryEnabled(k)=logical(loc.(boundaryNames{k}));
end
quantizationBoundaries=table(boundaryNames,boundaryRoles,boundaryEnabled, ...
    repmat(fmt.totalBits,numel(boundaryNames),1), ...
    repmat(fmt.fractionalBits,numel(boundaryNames),1), ...
    'VariableNames',{'Boundary','Role','Enabled','TotalBits','FractionalBits'});
pairingAudit=struct( ...
    'SharedPhysicalChannel',true, ...
    'SharedPilotObservation',true, ...
    'SharedTransmittedBits',true, ...
    'SharedDataNoisePerCSIcase',true, ...
    'PhysicalChannelQuantizedForPropagation',false, ...
    'PilotObservationDefinition','Yp = H*X + Np; Hhat = LS(Yp,X)', ...
    'PhysicalDataPropagationDefinition','y = H*w*s + n, with unquantized H', ...
    'SuppliedBaselineMatched',logical(reuseBaseline), ...
    'QuantizationBoundaries',quantizationBoundaries, ...
    'ArithmeticBetweenBoundaries','MATLAB double precision');
if ~isempty(outputDir)
    if ~exist(outputDir,'dir'), mkdir(outputDir); end
    writetable(results,fullfile(outputDir,'fixed_point_mimo_ber.csv'));
    writetable(evmResults,fullfile(outputDir,'fixed_point_mimo_evm.csv'));
    writetable(quantizationBoundaries, ...
        fullfile(outputDir,'fixed_point_mimo_boundaries.csv'));
    save(fullfile(outputDir,'fixed_point_mimo.mat'),'results','evmResults','cfg', ...
        'pilotNoiseVar','pairingAudit','quantizationBoundaries');
    f=figure('Visible','off','Color','w'); hold on;
    plot_ber(cfg.EbN0_dB,floatBerP,floatHighP,'bo-','Float perfect CSI');
    plot_ber(cfg.EbN0_dB,fixedBerP,fixedHighP,'rx-','Q4.12 perfect CSI');
    plot_ber(cfg.EbN0_dB,floatBerE,floatHighE,'bs--','Float estimated CSI');
    plot_ber(cfg.EbN0_dB,fixedBerE,fixedHighE,'r^--','Q4.12 estimated CSI');
    set(gca,'YScale','log');
    grid on; xticks(cfg.EbN0_dB); xlabel('E_b/N_0 (dB)'); ylabel('BER');
    title('Float vs Q4.12 BER; zero-error points show 95% upper bounds');
    legend('Location','northeast');
    exportgraphics(f,fullfile(outputDir,'fixed_point_mimo_ber.png'),'Resolution',180); close(f);
end
end

function [x, satCount, maxError]=quant_if(x,enabled,fmt,satCount,maxError)
if enabled
    [xq,st]=quantize_complex(x,fmt);
    x=xq; satCount=satCount+st.saturationCount;
    maxError=max(maxError,st.maxAbsError);
end
end

function plot_ber(x,y,upper,style,labelText)
idx=y>0;
semilogy(x(idx),y(idx),style,'LineWidth',1.3,'DisplayName',labelText);
if any(~idx)
    color=style(1); marker=style(2);
    semilogy(x(~idx),upper(~idx),'LineStyle','none','Marker',marker, ...
        'Color',color,'HandleVisibility','off');
end
end
