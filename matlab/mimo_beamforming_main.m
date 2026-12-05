function [results, evmResults, runStats, communicationDiagnostics] = ...
    mimo_beamforming_main(outputDir, cfg, hilExchangeFcn)


if nargin < 1, outputDir = ''; end
if nargin < 2 || isempty(cfg), cfg = struct(); end
if nargin < 3, hilExchangeFcn = []; end
cfg = mimo_default_config('mimo',cfg);

assert(cfg.Nt == 4 && cfg.Nr == 4, 'This project is configured for a 4x4 MIMO link.');
assert(cfg.frameBits > 0 && cfg.maxBits > 0 && ...
    mod(cfg.frameBits,2) == 0 && mod(cfg.maxBits,2) == 0, ...
    'frameBits and maxBits must be even for QPSK.');
assert(cfg.targetErrors > 0 && cfg.maxBits > 0, 'Simulation budgets must be positive.');
assert(ischar(cfg.beamformerMode) || (isstring(cfg.beamformerMode) && ...
    isscalar(cfg.beamformerMode)), 'beamformerMode must be ''offline'' or ''hil''.');
cfg.beamformerMode = lower(char(cfg.beamformerMode));
assert(any(strcmp(cfg.beamformerMode,{'offline','hil'})), ...
    'beamformerMode must be ''offline'' or ''hil''.');
diagnosticCfg = cfg.communicationDiagnostics;
assert(isstruct(diagnosticCfg) && isscalar(diagnosticCfg) && ...
    isfield(diagnosticCfg,'enabled') && ...
    (islogical(diagnosticCfg.enabled) || isnumeric(diagnosticCfg.enabled)) && ...
    isscalar(diagnosticCfg.enabled) && isfinite(double(diagnosticCfg.enabled)) && ...
    any(double(diagnosticCfg.enabled)==[0 1]), ...
    'communicationDiagnostics.enabled must be a true/false scalar.');
diagnosticsEnabled = logical(diagnosticCfg.enabled);
assert((isnumeric(diagnosticCfg.constellationSamplesPerSignal) || ...
    islogical(diagnosticCfg.constellationSamplesPerSignal)) && ...
    isscalar(diagnosticCfg.constellationSamplesPerSignal) && ...
    isfinite(double(diagnosticCfg.constellationSamplesPerSignal)) && ...
    diagnosticCfg.constellationSamplesPerSignal >= 1 && ...
    diagnosticCfg.constellationSamplesPerSignal == ...
    floor(diagnosticCfg.constellationSamplesPerSignal), ...
    'constellationSamplesPerSignal must be a positive integer.');
assert((isnumeric(diagnosticCfg.constellationSNRCount) || ...
    islogical(diagnosticCfg.constellationSNRCount)) && ...
    isscalar(diagnosticCfg.constellationSNRCount) && ...
    isfinite(double(diagnosticCfg.constellationSNRCount)) && ...
    diagnosticCfg.constellationSNRCount >= 1 && ...
    diagnosticCfg.constellationSNRCount == floor(diagnosticCfg.constellationSNRCount), ...
    'constellationSNRCount must be a positive integer.');
diagnosticCfg.channelMagnitudeBinEdges = ...
    double(diagnosticCfg.channelMagnitudeBinEdges(:).');
assert(numel(diagnosticCfg.channelMagnitudeBinEdges) >= 2 && ...
    all(isfinite(diagnosticCfg.channelMagnitudeBinEdges)) && ...
    all(diagnosticCfg.channelMagnitudeBinEdges >= 0) && ...
    all(diff(diagnosticCfg.channelMagnitudeBinEdges) > 0), ...
    'channelMagnitudeBinEdges must be a finite, increasing, nonnegative vector.');
cfg.communicationDiagnostics = diagnosticCfg;

if ~isempty(hilExchangeFcn)
    assert(isa(hilExchangeFcn,'function_handle'), ...
        'The optional HIL exchange argument must be a function handle.');
    assert(strcmp(cfg.beamformerMode,'hil'), ...
        'A mock exchange function is valid only in HIL mode.');
    acceleratorLink = hilExchangeFcn;
    transportKind = 'mock';
elseif strcmp(cfg.beamformerMode,'hil')
    assert(ischar(cfg.serialPort) || (isstring(cfg.serialPort) && ...
        isscalar(cfg.serialPort)), 'serialPort must be a character vector or scalar string.');
    assert(isnumeric(cfg.serialBaudRate) && isscalar(cfg.serialBaudRate) && ...
        isfinite(cfg.serialBaudRate) && cfg.serialBaudRate > 0, ...
        'serialBaudRate must be a positive finite scalar.');
    assert(isnumeric(cfg.serialTimeoutSeconds) && ...
        isscalar(cfg.serialTimeoutSeconds) && isfinite(cfg.serialTimeoutSeconds) && ...
        cfg.serialTimeoutSeconds > 0, ...
        'serialTimeoutSeconds must be a positive finite scalar.');
    if exist('serialport','file') == 0 && exist('serialport','builtin') == 0
        error('mimo_beamforming_main:SerialUnavailable', ...
            'MATLAB serialport support is unavailable; HIL mode cannot continue.');
    end
    serialConnection = serialport(char(cfg.serialPort),cfg.serialBaudRate, ...
        'DataBits',8,'Parity','none','StopBits',1, ...
        'Timeout',cfg.serialTimeoutSeconds);
    serialCleanup = onCleanup(@() delete(serialConnection));
    flush(serialConnection);
    acceleratorLink = serialConnection;
    transportKind = 'serial';
else
    assert(isempty(hilExchangeFcn), ...
        'An HIL exchange callback cannot be used in offline mode.');
    acceleratorLink = [];
    transportKind = 'offline';
end

oldRng = rng;
rngCleanup = onCleanup(@() rng(oldRng));
rng(cfg.seed, 'twister');

[X,pilotNoiseVar] = make_orthogonal_pilots(cfg.Nt,cfg.pilotSNR_dB);
Nt = cfg.Nt;
Nr = cfg.Nr;

nSNR = numel(cfg.EbN0_dB);
errorsP = zeros(nSNR,1);
errorsE = zeros(nSNR,1);
bitsP = zeros(nSNR,1);
bitsE = zeros(nSNR,1);
berP = zeros(nSNR,1);
berE = zeros(nSNR,1);
loP = zeros(nSNR,1); hiP = zeros(nSNR,1);
loE = zeros(nSNR,1); hiE = zeros(nSNR,1);
channelBlocks = zeros(nSNR,1);
blockSE_P = nan(nSNR,1); blockLoP = nan(nSNR,1); blockHiP = nan(nSNR,1);
blockSE_E = nan(nSNR,1); blockLoE = nan(nSNR,1); blockHiE = nan(nSNR,1);
evmRawEnergyP=zeros(nSNR,1); evmRawEnergyE=zeros(nSNR,1);
evmCorrectedEnergyP=zeros(nSNR,1); evmCorrectedEnergyE=zeros(nSNR,1);
evmReferenceEnergy=zeros(nSNR,1); postSNRP=zeros(nSNR,1); postSNRE=zeros(nSNR,1);
serialTransactionSeconds = 0;
hardwareTransactions = 0;
eigendecompositionSeconds = 0;
comparisonReferenceEigendecompositionSeconds = 0;
softwareDoubleGramSeconds = 0;
softwareGaussReferenceSeconds = 0;
requestPreparationSeconds = 0;
serialWriteCallSeconds = 0;
blockingResponseReadSeconds = 0;
responseValidationDecodeSeconds = 0;
estimatedMinimumUartWireSeconds = 0;
serialTimingTransactions = 0;
maxBeamformerProjectorGapVsDouble = NaN;
sumBeamformerProjectorGapVsDouble = 0;
maxEffectiveBeamformingGainDifferenceVsDouble = NaN;
sumEffectiveBeamformingGainDifferenceVsDouble = 0;
phaseInvariantComparisons = 0;
maxAbsGramErrorVsRtl = 0;
maxAbsGramErrorVsDouble = 0;
maxAbsGramSkew = 0;
simulationClock = tic;
communicationDiagnostics = struct();
diagnosticState = struct();
if diagnosticsEnabled
    diagnosticState = initialize_communication_diagnostics(cfg,nSNR,Nr);
end

for kSNR = 1:nSNR
    N0 = 1/(2*10^(cfg.EbN0_dB(kSNR)/10));
    errP = 0; errE = 0; nBits = 0;
    maxFrames = ceil(cfg.maxBits/cfg.frameBits);
    frameErrorsP = zeros(maxFrames,1); frameErrorsE = zeros(maxFrames,1);
    frameSizes = zeros(maxFrames,1); nFrames = 0;

    % Every generated frame contributes to both error counters and both
    % denominators. The loop ends after both cases reach the target or the
    % common per-SNR bit budget is exhausted.
    while nBits < cfg.maxBits && ...
            (errP < cfg.targetErrors || errE < cfg.targetErrors)
        thisBits = min(cfg.frameBits, cfg.maxBits-nBits);
        thisBits = thisBits-mod(thisBits,2);
        assert(thisBits > 0, 'No even-sized bit frame remains.');
        nSym = thisBits/2;

        H = (randn(Nr,Nt)+1i*randn(Nr,Nt))/sqrt(2);
        Np = sqrt(pilotNoiseVar/2) * ...
            (randn(Nr,Nt)+1i*randn(Nr,Nt));
        Yp = H*X + Np;
        Hhat = ls_channel_estimate(Yp,X);

        if diagnosticsEnabled
            h = H(:);
            hMagnitude = abs(h);
            hPower = hMagnitude.^2;
            estimationError = Hhat(:)-h;
            errorEnergy = sum(abs(estimationError).^2);
            channelEnergy = sum(hPower);
            blockNmse = errorEnergy/channelEnergy;
            diagnosticState.channelBlocks(kSNR) = ...
                diagnosticState.channelBlocks(kSNR)+1;
            diagnosticState.blockNmseSum(kSNR) = ...
                diagnosticState.blockNmseSum(kSNR)+blockNmse;
            diagnosticState.blockNmseSquareSum(kSNR) = ...
                diagnosticState.blockNmseSquareSum(kSNR)+blockNmse^2;
            diagnosticState.errorEnergySum(kSNR) = ...
                diagnosticState.errorEnergySum(kSNR)+errorEnergy;
            diagnosticState.channelEnergySum(kSNR) = ...
                diagnosticState.channelEnergySum(kSNR)+channelEnergy;
            diagnosticState.channelRealSum(kSNR) = ...
                diagnosticState.channelRealSum(kSNR)+sum(real(h));
            diagnosticState.channelRealSquareSum(kSNR) = ...
                diagnosticState.channelRealSquareSum(kSNR)+sum(real(h).^2);
            diagnosticState.channelImagSum(kSNR) = ...
                diagnosticState.channelImagSum(kSNR)+sum(imag(h));
            diagnosticState.channelImagSquareSum(kSNR) = ...
                diagnosticState.channelImagSquareSum(kSNR)+sum(imag(h).^2);
            diagnosticState.channelMagnitudeSum(kSNR) = ...
                diagnosticState.channelMagnitudeSum(kSNR)+sum(hMagnitude);
            diagnosticState.channelMagnitudeSquareSum(kSNR) = ...
                diagnosticState.channelMagnitudeSquareSum(kSNR)+sum(hMagnitude.^2);
            diagnosticState.channelPowerSquareSum(kSNR) = ...
                diagnosticState.channelPowerSquareSum(kSNR)+sum(hPower.^2);
            diagnosticState.channelMagnitudeMin(kSNR) = ...
                min(diagnosticState.channelMagnitudeMin(kSNR),min(hMagnitude));
            diagnosticState.channelMagnitudeMax(kSNR) = ...
                max(diagnosticState.channelMagnitudeMax(kSNR),max(hMagnitude));
            diagnosticState.channelFrobeniusEnergySum(kSNR) = ...
                diagnosticState.channelFrobeniusEnergySum(kSNR)+channelEnergy;
            edges = diagnosticCfg.channelMagnitudeBinEdges;
            finiteBinCounts = histcounts(hMagnitude,edges);
            overflowCount = sum(hMagnitude > edges(end));
            diagnosticState.channelMagnitudeHistogram(kSNR,:) = ...
                diagnosticState.channelMagnitudeHistogram(kSNR,:) + ...
                [finiteBinCounts,overflowCount];
        end

        doubleGramClock = tic;
        gramPerfect = H'*H;
        gramEstimated = Hhat'*Hhat;
        softwareDoubleGramSeconds = softwareDoubleGramSeconds+toc(doubleGramClock);

        if strcmp(cfg.beamformerMode,'hil')
            [gramPerfectFpga,transactionSeconds,transactionTiming] = ...
                fpga_gram_hil(H',H,acceleratorLink);
            serialTransactionSeconds = serialTransactionSeconds+transactionSeconds;
            hardwareTransactions = hardwareTransactions+1;
            requestPreparationSeconds = requestPreparationSeconds+ ...
                transactionTiming.requestPreparationSeconds;
            if strcmp(transportKind,'serial')
                serialWriteCallSeconds = serialWriteCallSeconds+ ...
                    transactionTiming.serialWriteCallSeconds;
                blockingResponseReadSeconds = blockingResponseReadSeconds+ ...
                    transactionTiming.blockingResponseReadSeconds;
                responseValidationDecodeSeconds = responseValidationDecodeSeconds+ ...
                    transactionTiming.responseValidationDecodeSeconds;
                estimatedMinimumUartWireSeconds = estimatedMinimumUartWireSeconds+ ...
                    transactionTiming.estimatedMinimumUartWireSeconds;
                serialTimingTransactions = serialTimingTransactions+1;
            end
            [gramEstimatedFpga,transactionSeconds,transactionTiming] = ...
                fpga_gram_hil(Hhat',Hhat,acceleratorLink);
            serialTransactionSeconds = serialTransactionSeconds+transactionSeconds;
            hardwareTransactions = hardwareTransactions+1;
            requestPreparationSeconds = requestPreparationSeconds+ ...
                transactionTiming.requestPreparationSeconds;
            if strcmp(transportKind,'serial')
                serialWriteCallSeconds = serialWriteCallSeconds+ ...
                    transactionTiming.serialWriteCallSeconds;
                blockingResponseReadSeconds = blockingResponseReadSeconds+ ...
                    transactionTiming.blockingResponseReadSeconds;
                responseValidationDecodeSeconds = responseValidationDecodeSeconds+ ...
                    transactionTiming.responseValidationDecodeSeconds;
                estimatedMinimumUartWireSeconds = estimatedMinimumUartWireSeconds+ ...
                    transactionTiming.estimatedMinimumUartWireSeconds;
                serialTimingTransactions = serialTimingTransactions+1;
            end

            referenceClock = tic;
            gramPerfectRtl = gauss_matmul_rtl_reference(H',H);
            gramEstimatedRtl = gauss_matmul_rtl_reference(Hhat',Hhat);
            softwareGaussReferenceSeconds = softwareGaussReferenceSeconds+toc(referenceClock);
            perfectRtlError = max(abs(gramPerfectFpga(:)-gramPerfectRtl(:)));
            estimatedRtlError = max(abs(gramEstimatedFpga(:)-gramEstimatedRtl(:)));
            if perfectRtlError ~= 0 || estimatedRtlError ~= 0
                error('mimo_beamforming_main:HILReferenceMismatch', ...
                    ['FPGA Gram matrix differs from the RTL-matched Q4.12 ', ...
                    'reference (perfect %.9g, estimated %.9g).'], ...
                    perfectRtlError,estimatedRtlError);
            end
            maxAbsGramErrorVsRtl = max([maxAbsGramErrorVsRtl, ...
                perfectRtlError,estimatedRtlError]);
            maxAbsGramErrorVsDouble = max([maxAbsGramErrorVsDouble, ...
                max(abs(gramPerfectFpga(:)-gramPerfect(:))), ...
                max(abs(gramEstimatedFpga(:)-gramEstimated(:)))]);
            perfectSkew = gramPerfectFpga-gramPerfectFpga';
            estimatedSkew = gramEstimatedFpga-gramEstimatedFpga';
            perfectSkew = max(abs(perfectSkew(:)));
            estimatedSkew = max(abs(estimatedSkew(:)));
            skewLimit = 4/4096+10*eps(4/4096);
            if perfectSkew > skewLimit || estimatedSkew > skewLimit
                error('mimo_beamforming_main:HILGramSymmetry', ...
                    ['FPGA Gram matrix exceeds the RTL arithmetic-shift ', ...
                    'symmetry bound (perfect %.9g, estimated %.9g).'], ...
                    perfectSkew,estimatedSkew);
            end
            maxAbsGramSkew = max([maxAbsGramSkew,perfectSkew,estimatedSkew]);
            % Per-product arithmetic shifts can break exact Hermitian symmetry
            % by up to four Q4.12 units; the validated FPGA Gram is averaged
            % with its conjugate transpose before the Hermitian eigensolve.
            gramPerfectFpga = (gramPerfectFpga+gramPerfectFpga')/2;
            gramEstimatedFpga = (gramEstimatedFpga+gramEstimatedFpga')/2;
        end

        eigenClock = tic;
        if strcmp(cfg.beamformerMode,'hil')
            wP = dominant_gram_beamformer(gramPerfectFpga);
            wE = dominant_gram_beamformer(gramEstimatedFpga);
        else
            wP = dominant_gram_beamformer(gramPerfect);
            wE = dominant_gram_beamformer(gramEstimated);
        end
        eigendecompositionSeconds = eigendecompositionSeconds+toc(eigenClock);

        if strcmp(cfg.beamformerMode,'hil')
            % Compare eigendirections through their projectors so an arbitrary
            % global complex phase from either eigensolver cannot look like an
            % error. Also compare the effective channel gains on the same H.
            referenceEigenClock = tic;
            wDoubleP = dominant_gram_beamformer(gramPerfect);
            wDoubleE = dominant_gram_beamformer(gramEstimated);
            comparisonReferenceEigendecompositionSeconds = ...
                comparisonReferenceEigendecompositionSeconds+toc(referenceEigenClock);
            projectorGapP = norm(wP*wP'-wDoubleP*wDoubleP','fro');
            projectorGapE = norm(wE*wE'-wDoubleE*wDoubleE','fro');
            gainDifferenceP = abs(norm(H*wP)^2-norm(H*wDoubleP)^2);
            gainDifferenceE = abs(norm(H*wE)^2-norm(H*wDoubleE)^2);
            projectorGaps = [projectorGapP,projectorGapE];
            gainDifferences = [gainDifferenceP,gainDifferenceE];
            if isnan(maxBeamformerProjectorGapVsDouble)
                maxBeamformerProjectorGapVsDouble = 0;
                maxEffectiveBeamformingGainDifferenceVsDouble = 0;
            end
            maxBeamformerProjectorGapVsDouble = max( ...
                maxBeamformerProjectorGapVsDouble,max(projectorGaps));
            sumBeamformerProjectorGapVsDouble = ...
                sumBeamformerProjectorGapVsDouble+sum(projectorGaps);
            maxEffectiveBeamformingGainDifferenceVsDouble = max( ...
                maxEffectiveBeamformingGainDifferenceVsDouble,max(gainDifferences));
            sumEffectiveBeamformingGainDifferenceVsDouble = ...
                sumEffectiveBeamformingGainDifferenceVsDouble+sum(gainDifferences);
            phaseInvariantComparisons = phaseInvariantComparisons+2;
        end
        assert(all(isfinite(real([wP;wE]))) && ...
            all(isfinite(imag([wP;wE]))) && ...
            abs(norm(wP)-1) < 1e-12 && abs(norm(wE)-1) < 1e-12, ...
            'Perfect or estimated Gram eigenvector is nonfinite or not unit norm.');
        gP = H*wP;
        gEactual = H*wE;
        gEestimated = Hhat*wE;
        if diagnosticsEnabled
            % Record same-frame effective channel gains for the weights chosen
            % from the FPGA-returned Gram matrices in HIL mode.
            diagnosticState.effectiveGainPerfectSum(kSNR) = ...
                diagnosticState.effectiveGainPerfectSum(kSNR)+norm(gP)^2;
            diagnosticState.effectiveGainEstimatedActualSum(kSNR) = ...
                diagnosticState.effectiveGainEstimatedActualSum(kSNR)+norm(gEactual)^2;
            diagnosticState.effectiveGainEstimatedChannelSum(kSNR) = ...
                diagnosticState.effectiveGainEstimatedChannelSum(kSNR)+norm(gEestimated)^2;
        end

        txBits = randi([0 1],thisBits,1);
        symbols = qpsk_mod(txBits);
        noiseP = sqrt(N0/2)*(randn(Nr,nSym)+1i*randn(Nr,nSym));
        noiseE = sqrt(N0/2)*(randn(Nr,nSym)+1i*randn(Nr,nSym));

        yP = gP*symbols.' + noiseP;
        yE = gEactual*symbols.' + noiseE;
        zP = linear_equalize(gP,yP);
        zE = linear_equalize(gEestimated,yE);

        % Accumulate both uncorrected EVM and frame-wise scalar gain/phase
        % corrected EVM. Frame-wise fitting avoids averaging unrelated
        % channel-block phase rotations into one correction.
        refEnergy=sum(abs(symbols).^2);
        evmReferenceEnergy(kSNR)=evmReferenceEnergy(kSNR)+refEnergy;
        evmP=evm_metrics(symbols,zP); evmE=evm_metrics(symbols,zE);
        evmRawEnergyP(kSNR)=evmRawEnergyP(kSNR)+evmP.rawRms^2*refEnergy;
        evmRawEnergyE(kSNR)=evmRawEnergyE(kSNR)+evmE.rawRms^2*refEnergy;
        evmCorrectedEnergyP(kSNR)=evmCorrectedEnergyP(kSNR)+ ...
            evmP.correctedRms^2*refEnergy;
        evmCorrectedEnergyE(kSNR)=evmCorrectedEnergyE(kSNR)+ ...
            evmE.correctedRms^2*refEnergy;
        postSNRP(kSNR)=postSNRP(kSNR)+norm(gP)^2/N0;
        postSNRE(kSNR)=postSNRE(kSNR)+ ...
            abs(gEestimated'*gEactual)^2/(norm(gEestimated)^2*N0);

        if diagnosticsEnabled
            gammaPerfect = norm(gP)^2/N0;
            gammaEstimated = abs(gEestimated'*gEactual)^2/ ...
                (norm(gEestimated)^2*N0);
            diagnosticState.postCombinerSNRPerfectSum(kSNR) = ...
                diagnosticState.postCombinerSNRPerfectSum(kSNR)+gammaPerfect;
            diagnosticState.postCombinerSNREstimatedSum(kSNR) = ...
                diagnosticState.postCombinerSNREstimatedSum(kSNR)+gammaEstimated;
            diagnosticState.spectralEfficiencyPerfectSum(kSNR) = ...
                diagnosticState.spectralEfficiencyPerfectSum(kSNR)+log2(1+gammaPerfect);
            diagnosticState.spectralEfficiencyEstimatedSum(kSNR) = ...
                diagnosticState.spectralEfficiencyEstimatedSum(kSNR)+log2(1+gammaEstimated);
            captureSlot = find(diagnosticState.constellationSNRIndices==kSNR,1);
            if ~isempty(captureSlot)
                captured = diagnosticState.constellationSampleCounts(captureSlot);
                sampleLimit = diagnosticCfg.constellationSamplesPerSignal;
                nCapture = min(sampleLimit-captured,nSym);
                if nCapture > 0
                    sampleRange = 1:nCapture;
                    diagnosticState.constellation.transmitted{captureSlot} = ...
                        [diagnosticState.constellation.transmitted{captureSlot}; ...
                        symbols(sampleRange)];
                    diagnosticState.constellation.receivedPerfectCSI{captureSlot} = ...
                        [diagnosticState.constellation.receivedPerfectCSI{captureSlot}, ...
                        yP(:,sampleRange)];
                    diagnosticState.constellation.receivedEstimatedCSI{captureSlot} = ...
                        [diagnosticState.constellation.receivedEstimatedCSI{captureSlot}, ...
                        yE(:,sampleRange)];
                    zPVector = zP(:);
                    zEVector = zE(:);
                    diagnosticState.constellation.equalizedPerfectCSIRaw{captureSlot} = ...
                        [diagnosticState.constellation.equalizedPerfectCSIRaw{captureSlot}; ...
                        zPVector(sampleRange)];
                    diagnosticState.constellation.equalizedEstimatedCSIRaw{captureSlot} = ...
                        [diagnosticState.constellation.equalizedEstimatedCSIRaw{captureSlot}; ...
                        zEVector(sampleRange)];
                    diagnosticState.constellation.equalizedPerfectCSICorrected{captureSlot} = ...
                        [diagnosticState.constellation.equalizedPerfectCSICorrected{captureSlot}; ...
                        zPVector(sampleRange)/evmP.fittedGainPhase];
                    diagnosticState.constellation.equalizedEstimatedCSICorrected{captureSlot} = ...
                        [diagnosticState.constellation.equalizedEstimatedCSICorrected{captureSlot}; ...
                        zEVector(sampleRange)/evmE.fittedGainPhase];
                    diagnosticState.constellationSampleCounts(captureSlot) = ...
                        captured+nCapture;
                end
            end
        end

        rxBitsP = qpsk_demod(zP(:));
        rxBitsE = qpsk_demod(zE(:));
        frameErrP = sum(rxBitsP ~= txBits);
        frameErrE = sum(rxBitsE ~= txBits);
        errP = errP + frameErrP;
        errE = errE + frameErrE;
        nFrames = nFrames+1;
        frameErrorsP(nFrames) = frameErrP;
        frameErrorsE(nFrames) = frameErrE;
        frameSizes(nFrames) = thisBits;
        nBits = nBits + thisBits;
    end

    errorsP(kSNR) = errP;
    errorsE(kSNR) = errE;
    bitsP(kSNR) = nBits;
    bitsE(kSNR) = nBits;
    berP(kSNR) = errP/nBits;
    berE(kSNR) = errE/nBits;
    [loP(kSNR),hiP(kSNR)] = wilson_interval(errP,nBits,0.95);
    [loE(kSNR),hiE(kSNR)] = wilson_interval(errE,nBits,0.95);
    channelBlocks(kSNR) = nFrames;
    postSNRP(kSNR)=postSNRP(kSNR)/nFrames;
    postSNRE(kSNR)=postSNRE(kSNR)/nFrames;
    [blockSE_P(kSNR),blockLoP(kSNR),blockHiP(kSNR)] = ...
        block_interval(frameErrorsP(1:nFrames)./frameSizes(1:nFrames), ...
        frameSizes(1:nFrames),errP);
    [blockSE_E(kSNR),blockLoE(kSNR),blockHiE(kSNR)] = ...
        block_interval(frameErrorsE(1:nFrames)./frameSizes(1:nFrames), ...
        frameSizes(1:nFrames),errE);

    fprintf(['MIMO Eb/N0=%2d dB | Perfect CSI: %d/%d (%.6g), ', ...
        'Estimated CSI: %d/%d (%.6g)\n'], cfg.EbN0_dB(kSNR), ...
        errP,nBits,berP(kSNR),errE,nBits,berE(kSNR));
end

if diagnosticsEnabled
    communicationDiagnostics = finalize_communication_diagnostics( ...
        diagnosticState,cfg,pilotNoiseVar);
end

evmRawP=sqrt(evmRawEnergyP./evmReferenceEnergy);
evmRawE=sqrt(evmRawEnergyE./evmReferenceEnergy);
evmCorrectedP=sqrt(evmCorrectedEnergyP./evmReferenceEnergy);
evmCorrectedE=sqrt(evmCorrectedEnergyE./evmReferenceEnergy);
evmResults=table(cfg.EbN0_dB(:),evmRawP,100*evmRawP,20*log10(evmRawP), ...
    evmCorrectedP,100*evmCorrectedP,20*log10(evmCorrectedP), ...
    evmRawE,100*evmRawE,20*log10(evmRawE), ...
    evmCorrectedE,100*evmCorrectedE,20*log10(evmCorrectedE), ...
    10*log10(postSNRP),10*log10(postSNRE), ...
    'VariableNames',{'EbN0_dB','RawEVM_PerfectCSI','RawEVMPercent_PerfectCSI', ...
    'RawEVMdB_PerfectCSI','CorrectedEVM_PerfectCSI','CorrectedEVMPercent_PerfectCSI', ...
    'CorrectedEVMdB_PerfectCSI','RawEVM_EstimatedCSI','RawEVMPercent_EstimatedCSI', ...
    'RawEVMdB_EstimatedCSI','CorrectedEVM_EstimatedCSI', ...
    'CorrectedEVMPercent_EstimatedCSI','CorrectedEVMdB_EstimatedCSI', ...
    'PostCombinerReceivedSNRdB_PerfectCSI','PostCombinerReceivedSNRdB_EstimatedCSI'});

results = table(cfg.EbN0_dB(:),channelBlocks,errorsP,bitsP,berP,loP,hiP, ...
    blockSE_P,blockLoP,blockHiP,errorsE,bitsE,berE,loE,hiE, ...
    blockSE_E,blockLoE,blockHiE, ...
    'VariableNames', {'EbN0_dB','ChannelBlocks','ErrorsPerfectCSI', ...
    'BitsPerfectCSI','BER_PerfectCSI','Wilson95Low_PerfectCSI', ...
    'Wilson95High_PerfectCSI','BlockSE_PerfectCSI', ...
    'Block95Low_PerfectCSI','Block95High_PerfectCSI', ...
    'ErrorsEstimatedCSI','BitsEstimatedCSI','BER_EstimatedCSI', ...
    'Wilson95Low_EstimatedCSI','Wilson95High_EstimatedCSI', ...
    'BlockSE_EstimatedCSI','Block95Low_EstimatedCSI','Block95High_EstimatedCSI'});

runStats = struct();
runStats.beamformerMode = cfg.beamformerMode;
runStats.transportKind = transportKind;
if strcmp(transportKind,'serial')
    runStats.serialPort = char(cfg.serialPort);
elseif strcmp(transportKind,'mock')
    runStats.serialPort = 'mock transport';
else
    runStats.serialPort = '';
end
runStats.channelBlocks = sum(channelBlocks);
runStats.hardwareTransactions = hardwareTransactions;
runStats.serialTransactionSeconds = serialTransactionSeconds;
runStats.meanSerialTransactionSeconds = serialTransactionSeconds/max(1,hardwareTransactions);
runStats.requestPreparationSeconds = requestPreparationSeconds;
runStats.serialWriteCallSeconds = serialWriteCallSeconds;
runStats.blockingResponseReadSeconds = blockingResponseReadSeconds;
runStats.responseValidationDecodeSeconds = responseValidationDecodeSeconds;
runStats.estimatedMinimumUartWireSeconds = estimatedMinimumUartWireSeconds;
runStats.serialTimingTransactions = serialTimingTransactions;
runStats.serialBaudRate = NaN;
if strcmp(transportKind,'serial')
    runStats.serialBaudRate = double(acceleratorLink.BaudRate);
end
runStats.fpgaComputationLatencySeconds = NaN;
runStats.fpgaComputationLatencyAvailable = false;
runStats.fpgaComputationLatencyLimitation = ...
    'GM4X/GR4X does not return an FPGA cycle counter; response-read time includes FPGA work, UART, and host scheduling.';
runStats.softwareDoubleGramSeconds = softwareDoubleGramSeconds;
runStats.softwareGaussReferenceSeconds = softwareGaussReferenceSeconds;
runStats.eigendecompositionSeconds = eigendecompositionSeconds;
runStats.comparisonReferenceEigendecompositionSeconds = ...
    comparisonReferenceEigendecompositionSeconds;
runStats.maxBeamformerProjectorGapVsDouble = maxBeamformerProjectorGapVsDouble;
runStats.meanBeamformerProjectorGapVsDouble = ...
    sumBeamformerProjectorGapVsDouble/max(1,phaseInvariantComparisons);
runStats.maxEffectiveBeamformingGainDifferenceVsDouble = ...
    maxEffectiveBeamformingGainDifferenceVsDouble;
runStats.meanEffectiveBeamformingGainDifferenceVsDouble = ...
    sumEffectiveBeamformingGainDifferenceVsDouble/max(1,phaseInvariantComparisons);
runStats.phaseInvariantComparisons = phaseInvariantComparisons;
runStats.simulationLoopSeconds = toc(simulationClock);
runStats.randomSeed = cfg.seed;
runStats.EbN0_dB = cfg.EbN0_dB;
runStats.targetErrors = cfg.targetErrors;
runStats.maxBits = cfg.maxBits;
runStats.frameBits = cfg.frameBits;
runStats.maxAbsGramErrorVsRtl = maxAbsGramErrorVsRtl;
runStats.maxAbsGramErrorVsDouble = maxAbsGramErrorVsDouble;
runStats.maxAbsGramSkew = maxAbsGramSkew;
if strcmp(transportKind,'offline')
    % These comparisons are only measured in the FPGA-backed path. Keep
    % unavailable values distinct from a measured zero error.
    runStats.softwareGaussReferenceSeconds = NaN;
    runStats.comparisonReferenceEigendecompositionSeconds = NaN;
    runStats.maxBeamformerProjectorGapVsDouble = NaN;
    runStats.meanBeamformerProjectorGapVsDouble = NaN;
    runStats.maxEffectiveBeamformingGainDifferenceVsDouble = NaN;
    runStats.meanEffectiveBeamformingGainDifferenceVsDouble = NaN;
    runStats.maxAbsGramErrorVsRtl = NaN;
    runStats.maxAbsGramErrorVsDouble = NaN;
    runStats.maxAbsGramSkew = NaN;
end

if ~isempty(outputDir)
    if ~exist(outputDir,'dir'), mkdir(outputDir); end
    writetable(results,fullfile(outputDir,'mimo_ber.csv'));
    save(fullfile(outputDir,'mimo_ber.mat'),'results','cfg','pilotNoiseVar');
    writetable(evmResults,fullfile(outputDir,'mimo_evm.csv'));
    save(fullfile(outputDir,'mimo_evm.mat'),'evmResults','cfg');
    save(fullfile(outputDir,'mimo_run_stats.mat'),'runStats');
    timing = table({runStats.beamformerMode},{runStats.transportKind}, ...
        {runStats.serialPort},runStats.channelBlocks,runStats.hardwareTransactions, ...
        runStats.serialTransactionSeconds,runStats.meanSerialTransactionSeconds, ...
        runStats.requestPreparationSeconds,runStats.serialWriteCallSeconds, ...
        runStats.blockingResponseReadSeconds,runStats.responseValidationDecodeSeconds, ...
        runStats.estimatedMinimumUartWireSeconds,runStats.softwareDoubleGramSeconds, ...
        runStats.softwareGaussReferenceSeconds,runStats.eigendecompositionSeconds, ...
        runStats.comparisonReferenceEigendecompositionSeconds, ...
        runStats.maxBeamformerProjectorGapVsDouble, ...
        runStats.meanBeamformerProjectorGapVsDouble, ...
        runStats.maxEffectiveBeamformingGainDifferenceVsDouble, ...
        runStats.meanEffectiveBeamformingGainDifferenceVsDouble, ...
        runStats.simulationLoopSeconds, ...
        runStats.maxAbsGramErrorVsRtl,runStats.maxAbsGramErrorVsDouble, ...
        runStats.maxAbsGramSkew, ...
        'VariableNames',{'BeamformerMode','Transport','SerialPort','ChannelBlocks', ...
        'Transactions','SerialTransactionSeconds','MeanTransactionSeconds', ...
        'RequestPreparationSeconds','SerialWriteCallSeconds', ...
        'BlockingResponseReadSeconds','ResponseValidationDecodeSeconds', ...
        'EstimatedMinimumUartWireSeconds','SoftwareDoubleGramSeconds', ...
        'SoftwareGaussReferenceSeconds','EigenDecompositionSeconds', ...
        'ComparisonReferenceEigenSeconds','MaxBeamformerProjectorGapVsDouble', ...
        'MeanBeamformerProjectorGapVsDouble','MaxEffectiveGainDifferenceVsDouble', ...
        'MeanEffectiveGainDifferenceVsDouble','SimulationLoopSeconds','MaxGramErrorVsRTL', ...
        'MaxGramErrorVsDouble','MaxGramSkew'});
    writetable(timing,fullfile(outputDir,'mimo_run_stats.csv'));

    if diagnosticsEnabled
        write_communication_diagnostics(outputDir,cfg,communicationDiagnostics,runStats);
    end

    f = figure('Visible','off','Color','w');
    hold on;
    idxP = berP > 0; idxE = berE > 0;
    hP = semilogy(cfg.EbN0_dB(idxP),berP(idxP),'-o','LineWidth',1.5);
    hE = semilogy(cfg.EbN0_dB(idxE),berE(idxE),'-s','LineWidth',1.5);
    hZP = semilogy(cfg.EbN0_dB(~idxP),hiP(~idxP),'v', ...
        'LineStyle','none','MarkerSize',7,'LineWidth',1.3);
    hZE = semilogy(cfg.EbN0_dB(~idxE),hiE(~idxE),'^', ...
        'LineStyle','none','MarkerSize',7,'LineWidth',1.3);
    set(gca,'YScale','log');
    grid on; xticks(cfg.EbN0_dB);
    xlabel('E_b/N_0 (dB)'); ylabel('BER');
    title('4x4 single-stream QPSK beamforming');
    legendHandles = gobjects(0,1);
    legendLabels = {};
    if any(idxP)
        legendHandles(end+1,1) = hP;
        legendLabels{end+1} = 'Perfect CSI measured';
    end
    if any(idxE)
        legendHandles(end+1,1) = hE;
        legendLabels{end+1} = 'Estimated CSI measured';
    end
    if any(~idxP)
        legendHandles(end+1,1) = hZP;
        legendLabels{end+1} = 'Perfect CSI: zero errors, Wilson 95% upper bound';
    end
    if any(~idxE)
        legendHandles(end+1,1) = hZE;
        legendLabels{end+1} = 'Estimated CSI: zero errors, Wilson 95% upper bound';
    end
    legend(legendHandles,legendLabels,'Location','northeast');
    positive = [berP(berP>0); berE(berE>0); hiP(hiP>0); hiE(hiE>0)];
    if ~isempty(positive)
        ylim([max(1e-8,min(positive)*0.5), max(positive)*2]);
    end
    exportgraphics(f,fullfile(outputDir,'mimo_ber.png'),'Resolution',180);
    close(f);

    f=figure('Visible','off','Color','w');
    plot(cfg.EbN0_dB,100*evmRawP,'-o','LineWidth',1.5); hold on;
    plot(cfg.EbN0_dB,100*evmCorrectedP,'--o','LineWidth',1.5);
    plot(cfg.EbN0_dB,100*evmRawE,'-s','LineWidth',1.5);
    plot(cfg.EbN0_dB,100*evmCorrectedE,'--s','LineWidth',1.5);
    grid on; xticks(cfg.EbN0_dB);
    xlabel('E_b/N_0 (dB)'); ylabel('RMS EVM (%)');
    title('EVM versus E_b/N_0; raw and per-frame scalar-corrected');
    legend('Perfect CSI raw','Perfect CSI gain/phase corrected', ...
        'Estimated CSI raw','Estimated CSI gain/phase corrected','Location','northeast');
    exportgraphics(f,fullfile(outputDir,'mimo_evm.png'),'Resolution',180);
    close(f);
end
end

function state = initialize_communication_diagnostics(cfg,nSNR,Nr)
% Allocate aggregate statistics and fixed-cap constellation buffers only.
diagCfg = cfg.communicationDiagnostics;
state = struct();
state.channelBlocks = zeros(nSNR,1);
state.blockNmseSum = zeros(nSNR,1);
state.blockNmseSquareSum = zeros(nSNR,1);
state.errorEnergySum = zeros(nSNR,1);
state.channelEnergySum = zeros(nSNR,1);
state.channelRealSum = zeros(nSNR,1);
state.channelRealSquareSum = zeros(nSNR,1);
state.channelImagSum = zeros(nSNR,1);
state.channelImagSquareSum = zeros(nSNR,1);
state.channelMagnitudeSum = zeros(nSNR,1);
state.channelMagnitudeSquareSum = zeros(nSNR,1);
state.channelPowerSquareSum = zeros(nSNR,1);
state.channelMagnitudeMin = inf(nSNR,1);
state.channelMagnitudeMax = zeros(nSNR,1);
state.channelFrobeniusEnergySum = zeros(nSNR,1);
state.channelMagnitudeHistogram = zeros(nSNR, ...
    numel(diagCfg.channelMagnitudeBinEdges));
state.postCombinerSNRPerfectSum = zeros(nSNR,1);
state.postCombinerSNREstimatedSum = zeros(nSNR,1);
state.effectiveGainPerfectSum = zeros(nSNR,1);
state.effectiveGainEstimatedActualSum = zeros(nSNR,1);
state.effectiveGainEstimatedChannelSum = zeros(nSNR,1);
state.spectralEfficiencyPerfectSum = zeros(nSNR,1);
state.spectralEfficiencyEstimatedSum = zeros(nSNR,1);
state.constellationSNRIndices = unique(round(linspace(1,nSNR, ...
    min(nSNR,diagCfg.constellationSNRCount))));
nSelected = numel(state.constellationSNRIndices);
state.constellationSampleCounts = zeros(nSelected,1);
state.constellation = struct();
state.constellation.transmitted = cell(nSelected,1);
state.constellation.receivedPerfectCSI = cell(nSelected,1);
state.constellation.receivedEstimatedCSI = cell(nSelected,1);
state.constellation.equalizedPerfectCSIRaw = cell(nSelected,1);
state.constellation.equalizedEstimatedCSIRaw = cell(nSelected,1);
state.constellation.equalizedPerfectCSICorrected = cell(nSelected,1);
state.constellation.equalizedEstimatedCSICorrected = cell(nSelected,1);
for k = 1:nSelected
    state.constellation.transmitted{k} = complex(zeros(0,1));
    state.constellation.receivedPerfectCSI{k} = complex(zeros(Nr,0));
    state.constellation.receivedEstimatedCSI{k} = complex(zeros(Nr,0));
    state.constellation.equalizedPerfectCSIRaw{k} = complex(zeros(0,1));
    state.constellation.equalizedEstimatedCSIRaw{k} = complex(zeros(0,1));
    state.constellation.equalizedPerfectCSICorrected{k} = complex(zeros(0,1));
    state.constellation.equalizedEstimatedCSICorrected{k} = complex(zeros(0,1));
end
end

function diagnostics = finalize_communication_diagnostics(state,cfg,pilotNoiseVar)
% Convert online aggregates and bounded samples to analysis-ready tables.
nSNR = numel(cfg.EbN0_dB);
blocks = state.channelBlocks;
coefficientCount = blocks*cfg.Nr*cfg.Nt;
meanBlockNmse = state.blockNmseSum./blocks;
stdBlockNmse = zeros(nSNR,1);
for k = 1:nSNR
    stdBlockNmse(k) = sample_std_from_sums(state.blockNmseSum(k), ...
        state.blockNmseSquareSum(k),blocks(k));
end
channelNmse = table(cfg.EbN0_dB(:),repmat(cfg.pilotSNR_dB,nSNR,1),blocks, ...
    meanBlockNmse,stdBlockNmse,stdBlockNmse./sqrt(blocks), ...
    state.errorEnergySum./state.channelEnergySum, ...
    10*log10(meanBlockNmse), ...
    'VariableNames',{'EbN0_dB','PilotSNR_dB','ChannelBlocks', ...
    'MeanBlockNMSE','StdBlockNMSE','SEBlockNMSE','PooledNMSE','MeanBlockNMSE_dB'});

meanReal = state.channelRealSum./coefficientCount;
meanImag = state.channelImagSum./coefficientCount;
meanMagnitude = state.channelMagnitudeSum./coefficientCount;
meanPower = state.channelEnergySum./coefficientCount;
stdReal = zeros(nSNR,1); stdImag = zeros(nSNR,1);
stdMagnitude = zeros(nSNR,1); stdPower = zeros(nSNR,1);
for k = 1:nSNR
    stdReal(k) = sample_std_from_sums(state.channelRealSum(k), ...
        state.channelRealSquareSum(k),coefficientCount(k));
    stdImag(k) = sample_std_from_sums(state.channelImagSum(k), ...
        state.channelImagSquareSum(k),coefficientCount(k));
    stdMagnitude(k) = sample_std_from_sums(state.channelMagnitudeSum(k), ...
        state.channelMagnitudeSquareSum(k),coefficientCount(k));
    stdPower(k) = sample_std_from_sums(state.channelEnergySum(k), ...
        state.channelPowerSquareSum(k),coefficientCount(k));
end
channelStatistics = table(cfg.EbN0_dB(:),blocks,coefficientCount, ...
    meanReal,stdReal,meanImag,stdImag,meanMagnitude,stdMagnitude, ...
    meanPower,stdPower,state.channelFrobeniusEnergySum./blocks, ...
    state.channelMagnitudeMin,state.channelMagnitudeMax, ...
    'VariableNames',{'EbN0_dB','ChannelBlocks','ChannelCoefficientCount', ...
    'MeanRealPart','StdRealPart','MeanImagPart','StdImagPart', ...
    'MeanMagnitude','StdMagnitude','MeanCoefficientPower','StdCoefficientPower', ...
    'MeanFrobeniusNormSquaredPerBlock','MinimumMagnitude','MaximumMagnitude'});

edges = cfg.communicationDiagnostics.channelMagnitudeBinEdges;
nBins = numel(edges);
histEbN0 = zeros(nSNR*nBins,1);
binLower = zeros(nSNR*nBins,1);
binUpper = zeros(nSNR*nBins,1);
binCenter = nan(nSNR*nBins,1);
histCount = zeros(nSNR*nBins,1);
empiricalProbability = zeros(nSNR*nBins,1);
empiricalDensity = nan(nSNR*nBins,1);
rayleighProbability = zeros(nSNR*nBins,1);
rayleighDensity = nan(nSNR*nBins,1);
row = 0;
for k = 1:nSNR
    for b = 1:nBins
        row = row+1;
        histEbN0(row) = cfg.EbN0_dB(k);
        histCount(row) = state.channelMagnitudeHistogram(k,b);
        empiricalProbability(row) = histCount(row)/coefficientCount(k);
        if b < nBins
            binLower(row) = edges(b);
            binUpper(row) = edges(b+1);
            binCenter(row) = (edges(b)+edges(b+1))/2;
            width = edges(b+1)-edges(b);
            empiricalDensity(row) = empiricalProbability(row)/width;
            rayleighProbability(row) = exp(-edges(b)^2)-exp(-edges(b+1)^2);
            rayleighDensity(row) = 2*binCenter(row)*exp(-binCenter(row)^2);
        else
            binLower(row) = edges(end);
            binUpper(row) = Inf;
            rayleighProbability(row) = exp(-edges(end)^2);
        end
    end
end
channelMagnitudeHistogram = table(histEbN0,binLower,binUpper,binCenter, ...
    histCount,empiricalProbability,empiricalDensity,rayleighProbability, ...
    rayleighDensity, ...
    'VariableNames',{'EbN0_dB','BinLower','BinUpper','BinCenter', ...
    'Count','EmpiricalProbability','EmpiricalDensity','RayleighExpectedProbability', ...
    'UnitCN_RayleighPDF'});

meanSNRPerfect = state.postCombinerSNRPerfectSum./blocks;
meanSNREstimated = state.postCombinerSNREstimatedSum./blocks;
effectiveChannelGain = table(cfg.EbN0_dB(:),blocks, ...
    state.effectiveGainPerfectSum./blocks, ...
    state.effectiveGainEstimatedActualSum./blocks, ...
    state.effectiveGainEstimatedChannelSum./blocks, ...
    'VariableNames',{'EbN0_dB','ChannelBlocks', ...
    'MeanEffectiveGain_PerfectCSI','MeanEffectiveGain_EstimatedBeamformerOnActualH', ...
    'MeanEstimatedReceiverChannelGain_EstimatedCSI'});
spectralEfficiencyReference = table(cfg.EbN0_dB(:),blocks, ...
    meanSNRPerfect,10*log10(meanSNRPerfect), ...
    meanSNREstimated,10*log10(meanSNREstimated), ...
    state.spectralEfficiencyPerfectSum./blocks, ...
    state.spectralEfficiencyEstimatedSum./blocks, ...
    'VariableNames',{'EbN0_dB','ChannelBlocks', ...
    'MeanPostCombinerSNRLinear_PerfectCSI','MeanPostCombinerSNRdB_PerfectCSI', ...
    'MeanPostCombinerSNRLinear_EstimatedCSI','MeanPostCombinerSNRdB_EstimatedCSI', ...
    'MeanIdealSingleStreamShannonReference_bpsHz_PerfectCSI', ...
    'MeanIdealSingleStreamShannonReference_bpsHz_EstimatedCSI'});

selectedIndices = state.constellationSNRIndices(:);
selectedSNR = cfg.EbN0_dB(selectedIndices(:));
constellationSamples = build_constellation_table( ...
    state.constellation,selectedSNR,cfg.Nr);
diagnostics = struct();
diagnostics.channelNmse = channelNmse;
diagnostics.channelStatistics = channelStatistics;
diagnostics.channelMagnitudeHistogram = channelMagnitudeHistogram;
diagnostics.effectiveChannelGain = effectiveChannelGain;
diagnostics.spectralEfficiencyReference = spectralEfficiencyReference;
diagnostics.constellation = state.constellation;
diagnostics.constellationSamples = constellationSamples;
diagnostics.constellationSNRIndices = selectedIndices;
diagnostics.constellationSNR_dB = selectedSNR(:);
diagnostics.constellationSampleCounts = state.constellationSampleCounts;
diagnostics.constellationSamplesPerSignalLimit = ...
    cfg.communicationDiagnostics.constellationSamplesPerSignal;
diagnostics.channelMagnitudeBinEdges = edges;
diagnostics.channelAssumption = ...
    'Independent block-fading H entries are iid CN(0,1); flat across each frame.';
diagnostics.nmseFormula = ...
    'Mean per block of ||Hhat-H||_F^2 / ||H||_F^2; pooled ratio also reported.';
diagnostics.pilotNoiseVariance = pilotNoiseVar;
diagnostics.pilotSNR_dB = cfg.pilotSNR_dB;
diagnostics.dataEbN0_dB = cfg.EbN0_dB;
diagnostics.randomSeed = cfg.seed;
end

function value = sample_std_from_sums(sumValue,sumSquareValue,sampleCount)
if sampleCount < 2
    value = NaN;
else
    numerator = sumSquareValue-(sumValue^2/sampleCount);
    value = sqrt(max(0,numerator)/(sampleCount-1));
end
end

function T = build_constellation_table(samples,snrValues,Nr)
rows = struct('EbN0_dB',zeros(0,1),'SignalStage',strings(0,1), ...
    'CSIMode',strings(0,1),'RxAntenna',zeros(0,1), ...
    'SampleIndex',zeros(0,1),'Real',zeros(0,1),'Imag',zeros(0,1));
for k = 1:numel(snrValues)
    rows = append_constellation_rows(rows,snrValues(k),'transmitted', ...
        'shared',0,samples.transmitted{k});
    received = samples.receivedPerfectCSI{k};
    for antenna = 1:Nr
        rows = append_constellation_rows(rows,snrValues(k),'received_raw', ...
            'perfect',antenna,received(antenna,:).');
    end
    rows = append_constellation_rows(rows,snrValues(k),'equalized_raw', ...
        'perfect',0,samples.equalizedPerfectCSIRaw{k});
    rows = append_constellation_rows(rows,snrValues(k), ...
        'equalized_gain_phase_corrected','perfect',0, ...
        samples.equalizedPerfectCSICorrected{k});
    received = samples.receivedEstimatedCSI{k};
    for antenna = 1:Nr
        rows = append_constellation_rows(rows,snrValues(k),'received_raw', ...
            'estimated',antenna,received(antenna,:).');
    end
    rows = append_constellation_rows(rows,snrValues(k),'equalized_raw', ...
        'estimated',0,samples.equalizedEstimatedCSIRaw{k});
    rows = append_constellation_rows(rows,snrValues(k), ...
        'equalized_gain_phase_corrected','estimated',0, ...
        samples.equalizedEstimatedCSICorrected{k});
end
T = table(rows.EbN0_dB,rows.SignalStage,rows.CSIMode,rows.RxAntenna, ...
    rows.SampleIndex,rows.Real,rows.Imag, ...
    'VariableNames',{'EbN0_dB','SignalStage','CSIMode','RxAntenna', ...
    'SampleIndex','Real','Imag'});
end

function rows = append_constellation_rows(rows,snr,stage,csiMode,antenna,symbols)
symbols = symbols(:);
n = numel(symbols);
if n == 0, return; end
rows.EbN0_dB = [rows.EbN0_dB;repmat(snr,n,1)];
rows.SignalStage = [rows.SignalStage;repmat(string(stage),n,1)];
rows.CSIMode = [rows.CSIMode;repmat(string(csiMode),n,1)];
rows.RxAntenna = [rows.RxAntenna;repmat(antenna,n,1)];
rows.SampleIndex = [rows.SampleIndex;(1:n).'];
rows.Real = [rows.Real;real(symbols)];
rows.Imag = [rows.Imag;imag(symbols)];
end

function write_communication_diagnostics(outputDir,cfg,d,runStats)
writetable(d.channelNmse,fullfile(outputDir,'mimo_channel_nmse.csv'));
writetable(d.channelStatistics,fullfile(outputDir,'mimo_channel_statistics.csv'));
writetable(d.channelMagnitudeHistogram, ...
    fullfile(outputDir,'mimo_channel_fading_histogram.csv'));
writetable(d.effectiveChannelGain, ...
    fullfile(outputDir,'mimo_effective_channel_gain.csv'));
writetable(d.spectralEfficiencyReference, ...
    fullfile(outputDir,'mimo_single_stream_spectral_efficiency_reference.csv'));
writetable(d.constellationSamples, ...
    fullfile(outputDir,'qpsk_constellation_samples.csv'));
save(fullfile(outputDir,'mimo_communication_diagnostics.mat'),'d','cfg','runStats');
fid = fopen(fullfile(outputDir,'mimo_communication_config.json'),'w');
assert(fid>=0,'Could not create communication diagnostics configuration JSON.');
jsonCleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',jsonencode(cfg));
write_communication_report(outputDir,cfg,d,runStats);
plot_communication_diagnostics(outputDir,cfg,d);
end

function write_communication_report(outputDir,cfg,d,runStats)
path = fullfile(outputDir,'mimo_communication_metrics.md');
fid = fopen(path,'w');
assert(fid>=0,'Could not create communication diagnostics report.');
reportCleanup = onCleanup(@() fclose(fid));
if strcmp(cfg.beamformerMode,'hil')
    if strcmp(runStats.transportKind,'serial')
        fprintf(fid,'# FPGA-in-the-loop MIMO communication metrics\n\n');
        fprintf(fid,['This report uses the same physical FPGA-in-the-loop frames as the BER/EVM results. ', ...
            'The FPGA computes the Q4.12 Gram matrices over GM4X/GR4X UART; MATLAB validates ', ...
            'those results and derives the beamforming weights from the returned matrices. ', ...
            'MATLAB generates the channel, pilots, QPSK data, propagation/noise, equalization, ', ...
            'BER/EVM, and communication diagnostics. Physical propagation uses full-precision H.\n\n']);
        fprintf(fid,'- Transport: `%s` on `%s` at `%g` baud.\n', ...
            runStats.transportKind,runStats.serialPort,runStats.serialBaudRate);
    else
        fprintf(fid,'# Mock FPGA-in-the-loop MIMO communication metrics\n\n');
        fprintf(fid,['This report uses the same mock HIL frames as the BER/EVM results. The mock exchange ', ...
            'emulates FPGA Q4.12 Gram results; no physical FPGA or UART was used. MATLAB validates ', ...
            'the emulated results and derives beamforming weights from them. MATLAB generates the ', ...
            'channel, pilots, QPSK data, propagation/noise, equalization, BER/EVM, and diagnostics.\n\n']);
        fprintf(fid,'- Transport: `%s`; physical hardware was not contacted.\n',runStats.transportKind);
    end
    fprintf(fid,'- FPGA transactions: `%d` for `%d` channel blocks (two Gram products per block).\n', ...
        runStats.hardwareTransactions,runStats.channelBlocks);
    fprintf(fid,'- Maximum FPGA versus RTL-matched Q4.12 Gram error: `%.9g`.\n\n', ...
        runStats.maxAbsGramErrorVsRtl);
    fprintf(fid,'- FPGA-selected beamformer comparison versus double reference: maximum projector gap `%.9g`, maximum effective-gain difference `%.9g`.\n\n', ...
        runStats.maxBeamformerProjectorGapVsDouble, ...
        runStats.maxEffectiveBeamformingGainDifferenceVsDouble);
else
    fprintf(fid,'# Offline MIMO communication metrics\n\n');
    fprintf(fid,'This report was generated from the same offline frames used for BER/EVM. No HIL or serial interface was used.\n\n');
end
fprintf(fid,'## Configuration\n\n');
fprintf(fid,'- Seed: `%d` using MATLAB `twister`.\n',cfg.seed);
fprintf(fid,'- Data sweep: `%s` dB Eb/N0.\n',mat2str(cfg.EbN0_dB));
fprintf(fid,'- Pilot SNR: `%.6g` dB, held fixed across the data Eb/N0 sweep. Only data-noise variance changes with Eb/N0.\n',cfg.pilotSNR_dB);
fprintf(fid,'- Budget: up to `%d` bits per Eb/N0, `%d` bits per frame, target `%d` bit errors per CSI branch.\n',cfg.maxBits,cfg.frameBits,cfg.targetErrors);
fprintf(fid,['- Constellation capture: at most `%d` symbols per transmitted/equalized ', ...
    'stream, and per receive antenna and CSI branch for raw receive samples, ', ...
    'at each selected Eb/N0; selected points: `%s` dB. Samples are taken ', ...
    'deterministically from the earliest simulated frames.\n'], ...
    d.constellationSamplesPerSignalLimit,mat2str(d.constellationSNR_dB.'));
fprintf(fid,'\n## Channel model and estimation error\n\n');
fprintf(fid,'The simulation uses iid `H(m,n) ~ CN(0,1)` coefficients and one independent flat-fading channel matrix per frame. Each matrix is constant across that frame. There is no multipath, frequency selectivity, or temporal channel correlation in this model. The fading table and histogram use the actual H matrices generated by this run.\n\n');
fprintf(fid,'Per-block NMSE is `||Hhat-H||_F^2 / ||H||_F^2`; the reported `MeanBlockNMSE` is the arithmetic mean over channel blocks at each data Eb/N0. `PooledNMSE` is the ratio of summed error energy to summed channel energy. Because pilot SNR is fixed, differences across Eb/N0 rows are Monte Carlo variation from independently generated blocks, not a pilot-SNR sweep.\n\n');
fprintf(fid,'| Eb/N0 (dB) | Blocks | Mean block NMSE | Pooled NMSE | Mean channel coefficient power | Mean magnitude |\n|---:|---:|---:|---:|---:|---:|\n');
for k = 1:height(d.channelNmse)
    fprintf(fid,'| %.6g | %d | %.8g | %.8g | %.8g | %.8g |\n', ...
        d.channelNmse.EbN0_dB(k),d.channelNmse.ChannelBlocks(k), ...
        d.channelNmse.MeanBlockNMSE(k),d.channelNmse.PooledNMSE(k), ...
        d.channelStatistics.MeanCoefficientPower(k), ...
        d.channelStatistics.MeanMagnitude(k));
end
fprintf(fid,'\n## Constellation stages\n\n');
fprintf(fid,'`transmitted` is the ideal unit-energy QPSK sequence. `received_raw` is the pre-combiner receive signal for each antenna and includes channel gain and data AWGN. `equalized_raw` is the existing matched-filter output before any additional correction. `equalized_gain_phase_corrected` is a separate visualization using the same per-frame least-squares complex scalar fit used by the corrected EVM metric. That correction is not applied to the BER detector or the raw received points.\n\n');
fprintf(fid,'Constellation samples are a deterministic prefix, capped per signal at each selected Eb/N0. See `qpsk_constellation_samples.csv` and the two constellation PNGs.\n\n');
fprintf(fid,'## Effective channel gain\n\n');
fprintf(fid,'The effective-gain table summarizes `||H*w||^2` using the actual channel and the beamforming weights used by the communication loop. For estimated CSI, it also reports `||Hhat*w||^2`, the channel used by the receiver equalizer. In HIL mode, the weights come from the validated FPGA-returned Gram matrices. These values are accumulated from the existing frames.\n\n');
fprintf(fid,'| Eb/N0 (dB) | Perfect CSI actual gain | Estimated beamformer on actual H | Estimated receiver channel gain |\n|---:|---:|---:|---:|\n');
for k = 1:height(d.effectiveChannelGain)
    fprintf(fid,'| %.6g | %.8g | %.8g | %.8g |\n', ...
        d.effectiveChannelGain.EbN0_dB(k), ...
        d.effectiveChannelGain.MeanEffectiveGain_PerfectCSI(k), ...
        d.effectiveChannelGain.MeanEffectiveGain_EstimatedBeamformerOnActualH(k), ...
        d.effectiveChannelGain.MeanEstimatedReceiverChannelGain_EstimatedCSI(k));
end
fprintf(fid,'\nSee `mimo_effective_channel_gain.csv` for the full table.\n\n');
fprintf(fid,'## Ideal single-stream rate reference\n\n');
fprintf(fid,'The optional rate curve is the block average of `log2(1+gamma_b)` using the same noise-limited post-combiner SNR definition as the simulation. It assumes ideal Gaussian signaling over a single scalar AWGN channel. It is a theoretical single-stream Shannon reference, not measured QPSK spectral efficiency and not multi-stream MIMO capacity.\n\n');
fprintf(fid,'| Eb/N0 (dB) | Perfect CSI reference (bit/s/Hz) | Estimated CSI reference (bit/s/Hz) |\n|---:|---:|---:|\n');
for k = 1:height(d.spectralEfficiencyReference)
    fprintf(fid,'| %.6g | %.8g | %.8g |\n', ...
        d.spectralEfficiencyReference.EbN0_dB(k), ...
        d.spectralEfficiencyReference.MeanIdealSingleStreamShannonReference_bpsHz_PerfectCSI(k), ...
        d.spectralEfficiencyReference.MeanIdealSingleStreamShannonReference_bpsHz_EstimatedCSI(k));
end
fprintf(fid,'\n## Files\n\n');
fprintf(fid,'- Numeric data: `mimo_channel_nmse.csv`, `mimo_channel_statistics.csv`, `mimo_channel_fading_histogram.csv`, `mimo_effective_channel_gain.csv`, `mimo_single_stream_spectral_efficiency_reference.csv`, `qpsk_constellation_samples.csv`.\n');
fprintf(fid,'- MATLAB tables, bounded samples, and configuration: `mimo_communication_diagnostics.mat`; JSON configuration: `mimo_communication_config.json`.\n');
fprintf(fid,'- Plots: `mimo_channel_nmse.png`, `mimo_channel_statistics.png`, `mimo_channel_fading.png`, `mimo_effective_channel_gain.png`, `mimo_single_stream_spectral_efficiency_reference.png`, `qpsk_constellation_tx_rx.png`, `qpsk_constellation_equalized.png`.\n');
end

function plot_communication_diagnostics(outputDir,cfg,d)
f = figure('Visible','off','Color','w');
plot(d.effectiveChannelGain.EbN0_dB, ...
    d.effectiveChannelGain.MeanEffectiveGain_PerfectCSI,'-o','LineWidth',1.4);
hold on;
plot(d.effectiveChannelGain.EbN0_dB, ...
    d.effectiveChannelGain.MeanEffectiveGain_EstimatedBeamformerOnActualH,'-s', ...
    'LineWidth',1.4);
plot(d.effectiveChannelGain.EbN0_dB, ...
    d.effectiveChannelGain.MeanEstimatedReceiverChannelGain_EstimatedCSI,'-^', ...
    'LineWidth',1.4);
grid on; xticks(cfg.EbN0_dB); xlabel('Data E_b/N_0 (dB)');
ylabel('Mean effective channel gain, ||g||^2');
title('Effective channel gains from communication frames');
legend({'Perfect CSI: ||H w_P||^2', ...
    'Estimated beamformer on actual H: ||H w_E||^2', ...
    'Estimated receiver channel: ||Hhat w_E||^2'},'Location','best');
exportgraphics(f,fullfile(outputDir,'mimo_effective_channel_gain.png'), ...
    'Resolution',180);
close(f);

f = figure('Visible','off','Color','w');
semilogy(d.channelNmse.EbN0_dB,d.channelNmse.MeanBlockNMSE,'-o', ...
    'LineWidth',1.5,'MarkerSize',6);
grid on; xticks(cfg.EbN0_dB); xlabel('Data E_b/N_0 (dB)');
ylabel('Mean per-block channel NMSE');
title(sprintf('LS channel-estimation NMSE (pilot SNR fixed at %.1f dB)',cfg.pilotSNR_dB));
exportgraphics(f,fullfile(outputDir,'mimo_channel_nmse.png'),'Resolution',180);
close(f);

f = figure('Visible','off','Color','w');
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
nexttile;
plot(d.channelStatistics.EbN0_dB,d.channelStatistics.MeanCoefficientPower, ...
    '-o','LineWidth',1.4); hold on; yline(1,'--k','Unit-power expectation');
grid on; xticks(cfg.EbN0_dB); xlabel('Data E_b/N_0 (dB)');
ylabel('Mean |H_{m,n}|^2'); title('Actual coefficient power');
nexttile;
plot(d.channelStatistics.EbN0_dB,d.channelStatistics.MeanMagnitude, ...
    '-s','LineWidth',1.4); hold on; yline(sqrt(pi)/2,'--k','Rayleigh expectation');
grid on; xticks(cfg.EbN0_dB); xlabel('Data E_b/N_0 (dB)');
ylabel('Mean |H_{m,n}|'); title('Actual coefficient magnitude');
exportgraphics(f,fullfile(outputDir,'mimo_channel_statistics.png'),'Resolution',180);
close(f);

f = figure('Visible','off','Color','w'); hold on;
snrs = unique(d.channelMagnitudeHistogram.EbN0_dB,'stable');
for k = 1:numel(snrs)
    rows = d.channelMagnitudeHistogram.EbN0_dB==snrs(k) & ...
        isfinite(d.channelMagnitudeHistogram.EmpiricalDensity);
    plot(d.channelMagnitudeHistogram.BinCenter(rows), ...
        d.channelMagnitudeHistogram.EmpiricalDensity(rows),'-o', ...
        'LineWidth',1,'MarkerSize',3,'DisplayName',sprintf('%.0f dB',snrs(k)));
end
r = linspace(0,4,300);
plot(r,2*r.*exp(-r.^2),'k--','LineWidth',1.5, ...
    'DisplayName','Unit CN(0,1) Rayleigh PDF');
grid on; xlabel('|H_{m,n}|'); ylabel('Probability density');
title('Observed flat-Rayleigh coefficient magnitudes');
legend('Location','northeastoutside');
exportgraphics(f,fullfile(outputDir,'mimo_channel_fading.png'),'Resolution',180);
close(f);

f = figure('Visible','off','Color','w');
plot(d.spectralEfficiencyReference.EbN0_dB, ...
    d.spectralEfficiencyReference.MeanIdealSingleStreamShannonReference_bpsHz_PerfectCSI, ...
    '-o','LineWidth',1.5); hold on;
plot(d.spectralEfficiencyReference.EbN0_dB, ...
    d.spectralEfficiencyReference.MeanIdealSingleStreamShannonReference_bpsHz_EstimatedCSI, ...
    '-s','LineWidth',1.5);
grid on; xticks(cfg.EbN0_dB); xlabel('Data E_b/N_0 (dB)');
ylabel('Ideal single-stream reference (bit/s/Hz)');
title('Theoretical Gaussian-input Shannon reference, not measured QPSK rate');
legend('Perfect CSI','Estimated CSI','Location','northwest');
exportgraphics(f,fullfile(outputDir, ...
    'mimo_single_stream_spectral_efficiency_reference.png'),'Resolution',180);
close(f);

snrs = d.constellationSNR_dB(:);
f = figure('Visible','off','Color','w','Position',[100 100 1400 900]);
tiledlayout(numel(snrs),3,'TileSpacing','compact','Padding','compact');
for k = 1:numel(snrs)
    nexttile; scatter_constellation(d.constellation.transmitted{k});
    title(sprintf('Tx QPSK | %.0f dB',snrs(k)));
    nexttile; scatter_constellation(d.constellation.receivedPerfectCSI{k}(:));
    title(sprintf('Raw Rx, perfect CSI | %.0f dB',snrs(k)));
    nexttile; scatter_constellation(d.constellation.receivedEstimatedCSI{k}(:));
    title(sprintf('Raw Rx, estimated CSI | %.0f dB',snrs(k)));
end
sgtitle('Transmitted and pre-combiner receive samples; all receive antennas pooled');
exportgraphics(f,fullfile(outputDir,'qpsk_constellation_tx_rx.png'),'Resolution',180);
close(f);

f = figure('Visible','off','Color','w','Position',[100 100 1700 1050]);
tiledlayout(numel(snrs),4,'TileSpacing','compact','Padding','compact');
for k = 1:numel(snrs)
    nexttile; scatter_constellation(d.constellation.equalizedPerfectCSIRaw{k});
    title(sprintf('Perf CSI raw | %.0f dB',snrs(k)));
    nexttile; scatter_constellation(d.constellation.equalizedPerfectCSICorrected{k});
    title(sprintf('Perf CSI corrected | %.0f dB',snrs(k)));
    nexttile; scatter_constellation(d.constellation.equalizedEstimatedCSIRaw{k});
    title(sprintf('Est CSI raw | %.0f dB',snrs(k)));
    nexttile; scatter_constellation(d.constellation.equalizedEstimatedCSICorrected{k});
    title(sprintf('Est CSI corrected | %.0f dB',snrs(k)));
end
sgtitle(['Equalized symbols; corrected panels use a separate per-frame ', ...
    'complex gain/phase fit and are not detector inputs']);
exportgraphics(f,fullfile(outputDir,'qpsk_constellation_equalized.png'),'Resolution',180);
close(f);
end

function scatter_constellation(symbols)
symbols = symbols(:);
scatter(real(symbols),imag(symbols),8,'filled');
axis equal; grid on; xlabel('In-phase'); ylabel('Quadrature');
end

function [se,lower,upper] = block_interval(blockRates,blockSizes,totalErrors)
% Normal interval from independent channel-block BERs. It is left undefined
% for zero observed errors; Wilson upper bounds remain in the result table.
se = NaN; lower = NaN; upper = NaN;
nBlocks = numel(blockRates);
if nBlocks < 2 || totalErrors == 0
    return;
end
weights = blockSizes(:)/sum(blockSizes);
rates = blockRates(:);
meanRate = sum(weights.*rates);
denom = 1-sum(weights.^2);
if denom <= 0
    return;
end
weightedVariance = sum(weights.*(rates-meanRate).^2)/denom;
se = sqrt(max(0,weightedVariance*sum(weights.^2)));
lower = max(0,meanRate-1.95996398454005*se);
upper = min(1,meanRate+1.95996398454005*se);
end
