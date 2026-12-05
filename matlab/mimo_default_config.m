function cfg = mimo_default_config(mode, overrides)
%MIMO_DEFAULT_CONFIG Central defaults for the MATLAB-only model.
% Modes are 'mimo', 'siso', 'ls', 'reference', 'gain', 'fixed', or 'all'.
if nargin < 1 || isempty(mode), mode = 'all'; end
if nargin < 2 || isempty(overrides), overrides = struct(); end

cfg = struct();
cfg.Nt = 4;
cfg.Nr = 4;
% Offline is the default for every existing workflow. HIL is enabled only
% by an explicit configuration or main('hil') request.
cfg.beamformerMode = 'offline';
cfg.serialPort = 'COM8';
cfg.serialBaudRate = 115200;
cfg.serialTimeoutSeconds = 5;
cfg.bitsPerSymbol = 2;
cfg.EbN0_dB = 0:2:12;
cfg.pilotSNR_dB = 20;
cfg.pilotSNR_sweep = 0:5:30;
cfg.targetErrors = 200;
cfg.maxBits = 2000000;
cfg.frameBits = 20000;
cfg.lsRealizations = 2000;
cfg.conditionalChannels = 10000;
cfg.gainRealizations = 2000;
% Physical validation targets. The validation run is explicit in main('hil')
% and uses two real GM4X UART transactions per independent channel.
cfg.fpgaValidation = struct('enabled',true,'realizations',1000, ...
    'seed',240526,'nearRepeatedEigenvalueTolerance',1e-6);
cfg.seeds = struct('mimo',240517,'siso',240518,'ls',240519, ...
    'conditionalReference',240520,'unitTests',240521, ...
    'gain',240523,'fixedPoint',240524,'sqnr',240525);
cfg.fixedPoint = struct();
cfg.fixedPoint.totalBits = 16;
cfg.fixedPoint.fractionalBits = 12;
cfg.fixedPoint.fractionalSweep = 4:14;
cfg.fixedPoint.overflowMode = 'saturate';
cfg.fixedPoint.rounding = 'nearest_ties_away_from_zero';
% perfectChannelInput quantizes only the digital matrix passed to the
% perfect-CSI beamformer; physical propagation always uses full-precision H.
cfg.fixedPoint.quantizeLocations = struct('symbols',true, ...
    'perfectChannelInput',true, ...
    'channelEstimate',true,'beamformer',true,'effectiveChannel',true, ...
    'receivedSamples',true,'equalizedSymbols',true);
cfg.fixedPoint.sqnrSamples = 100000;
% Optional communication diagnostics are disabled for direct component calls.
% main enables them by default for its full-model HIL entry path.
cfg.communicationDiagnostics = struct();
cfg.communicationDiagnostics.enabled = false;
cfg.communicationDiagnostics.constellationSamplesPerSignal = 1000;
cfg.communicationDiagnostics.constellationSNRCount = 3;
cfg.communicationDiagnostics.channelMagnitudeBinEdges = 0:0.25:4;

switch lower(mode)
    case 'mimo'
        cfg.seed = cfg.seeds.mimo;
    case 'siso'
        cfg.seed = cfg.seeds.siso;
    case 'ls'
        cfg.pilotSNR_dB = cfg.pilotSNR_sweep;
        cfg.realizations = cfg.lsRealizations;
        cfg.seed = cfg.seeds.ls;
    case 'reference'
        cfg.channels = cfg.conditionalChannels;
        cfg.seed = cfg.seeds.conditionalReference;
    case 'gain'
        cfg.realizations = cfg.gainRealizations;
        cfg.seed = cfg.seeds.gain;
    case 'fixed'
        cfg.seed = cfg.seeds.fixedPoint;
    case 'all'
        cfg.seed = cfg.seeds.mimo;
    otherwise
        error('mimo_default_config:UnknownMode','Unknown configuration mode: %s',mode);
end

if ~isstruct(overrides) || ~isscalar(overrides)
    error('mimo_default_config:Overrides','Overrides must be a scalar structure.');
end
names = fieldnames(overrides);
for k = 1:numel(names)
    name = names{k};
    if strcmp(name,'fixedPoint') && isstruct(overrides.fixedPoint)
        fpNames = fieldnames(overrides.fixedPoint);
        for j = 1:numel(fpNames)
            fpName = fpNames{j};
            if strcmp(fpName,'quantizeLocations') && ...
                    isstruct(overrides.fixedPoint.quantizeLocations)
                locNames = fieldnames(overrides.fixedPoint.quantizeLocations);
                for m = 1:numel(locNames)
                    locName = locNames{m};
                    % Accept the former name as an alias for the digital input
                    % to the perfect-CSI SVD. It never quantizes propagation.
                    if strcmp(locName,'channel')
                        locName = 'perfectChannelInput';
                    end
                    cfg.fixedPoint.quantizeLocations.(locName) = ...
                        overrides.fixedPoint.quantizeLocations.(locNames{m});
                end
            else
                cfg.fixedPoint.(fpName) = overrides.fixedPoint.(fpName);
            end
        end
    elseif strcmp(name,'communicationDiagnostics') && ...
            isstruct(overrides.communicationDiagnostics)
        diagnosticNames = fieldnames(overrides.communicationDiagnostics);
        for j = 1:numel(diagnosticNames)
            diagnosticName = diagnosticNames{j};
            cfg.communicationDiagnostics.(diagnosticName) = ...
                overrides.communicationDiagnostics.(diagnosticName);
        end
    elseif strcmp(name,'fpgaValidation') && isstruct(overrides.fpgaValidation)
        fpgaNames = fieldnames(overrides.fpgaValidation);
        for j = 1:numel(fpgaNames)
            cfg.fpgaValidation.(fpgaNames{j}) = overrides.fpgaValidation.(fpgaNames{j});
        end
    else
        cfg.(name) = overrides.(name);
    end
end
end
