function summary = main(mode, options)

experimentOptions = struct( ...
    'includeSiso',true, ...
    'includeLs',true, ...
    'includeConditionalReference',true, ...
    'includeBeamformingGain',true, ...
    'includeFixedPointSqnr',true, ...
    'includeFixedPointMimo',true, ...
    'includeCommunicationDiagnostics',true);


if nargin < 1 || isempty(mode), mode = 'hil'; end
if nargin < 2 || isempty(options), options = struct(); end
assert(ischar(mode) || (isstring(mode) && isscalar(mode)), ...
    'main:InvalidMode','Mode must be quick, full, experiment, hil, or compare.');
mode = lower(char(mode));
validModes = {'quick','full','experiment','hil','compare'};
assert(any(strcmp(mode,validModes)),'main:InvalidMode', ...
    'Unknown mode "%s". Choose quick, full, experiment, hil, or compare.',mode);
assert(isstruct(options) && isscalar(options),'main:InvalidOptions', ...
    'Options must be a scalar structure.');

projectDir = fileparts(mfilename('fullpath'));
oldPath = path;
addpath(projectDir);
pathCleanup = onCleanup(@() path(oldPath));
if strcmp(mode,'experiment')
    experimentOptions = merge_options(experimentOptions,options);
elseif strcmp(mode,'hil')
    hilCfg = mimo_default_config('mimo',options);
    hilCfg.beamformerMode = 'hil';
    % Full-model HIL diagnostics reuse the same frames and do not issue
    % additional FPGA transactions. Preserve an explicit caller override.
    if ~isfield(options,'communicationDiagnostics') || ...
            ~isstruct(options.communicationDiagnostics) || ...
            ~isfield(options.communicationDiagnostics,'enabled')
        hilCfg.communicationDiagnostics.enabled = true;
    end
elseif strcmp(mode,'compare')
    comparisonCfg = mimo_default_config('mimo',options);
elseif ~isempty(fieldnames(options))
    error('main:UnexpectedOptions', ...
        'Options are accepted only in experiment or hil mode.');
end
validate_experiment_options(experimentOptions);

outputDir = make_run_directory(projectDir,mode);
stageNames = {};
stageStatuses = {};
stageSeconds = [];
stageDetails = {};
metrics = struct();
currentStage = '';
failureStage = '';
startedAt = datetime('now','Format','yyyy-MM-dd HH:mm:ss');
startClock = tic;
stageClock = [];
if ~strcmp(mode,'full')
    diary(fullfile(outputDir,'main.log'));
end
diaryCleanup = onCleanup(@() diary('off'));

fprintf('MATLAB MIMO workflow: %s\n',mode);
fprintf('MATLAB version: %s (%s)\n',version,version('-release'));
fprintf('Output directory: %s\n\n',outputDir);

try
    switch mode
        case 'quick'
            metrics.Checks = run_stage('Deterministic model checks', ...
                @() validate_mimo_model(outputDir), ...
                'QPSK, noise, beamformer, receiver, fixed-point and repeatability checks.');
            metrics.FPGAValidationMath = run_stage('FPGA validation metric checks', ...
                @() validate_fpga_validation_model(), ...
                'Software-only error, zero-norm, complex, alignment, gain and paired-random-input checks.');

        case 'full'
            validation = run_stage('Full validation suite', ...
                @() run_validation(outputDir), ...
                'Complete existing correctness suite and optional analyses.');
            stageNames = validation.StageResults.Stage;
            stageStatuses = validation.StageResults.Status;
            stageSeconds = validation.StageResults.RuntimeSeconds;
            stageDetails = validation.StageResults.Details;
            metrics = validation.Metrics;

        case 'experiment'
            mimoCfg = mimo_default_config('mimo');
            mimoCfg.communicationDiagnostics.enabled = ...
                experimentOptions.includeCommunicationDiagnostics;
            bundle = run_stage('Main MIMO BER and EVM simulation', ...
                @() run_mimo(outputDir,mimoCfg), ...
                'One paired simulation; EVM, channel NMSE, fading statistics, bounded constellations, and rate reference use the same frames.');
            mimo = bundle.MIMO;
            metrics.MIMO = mimo;
            metrics.MIMO_EVM = bundle.EVM;
            metrics.MIMO_RunStats = bundle.RunStats;
            metrics.MIMO_CommunicationDiagnostics = ...
                bundle.CommunicationDiagnostics;
            metrics.PerformanceBenchmark = run_stage( ...
                'Software and HIL timing benchmark', ...
                @() benchmark_mimo_operations(mimoCfg,bundle.RunStats), ...
                'Measures software kernels; records workflow timings and labels unavailable FPGA timing explicitly.');

            if experimentOptions.includeSiso
                metrics.SISO = run_stage('SISO Rayleigh BER', ...
                    @() siso_rayleigh_validation(outputDir), ...
                    'Optional seeded SISO Rayleigh QPSK sweep.');
            else
                record_stage('SISO Rayleigh BER','SKIPPED',0,'Disabled in experiment options.');
            end

            if experimentOptions.includeLs
                metrics.LS = run_stage('LS channel estimator', ...
                    @() ls_estimator_validation(outputDir), ...
                    'Optional pooled LS NMSE sweep.');
            else
                record_stage('LS channel estimator','SKIPPED',0,'Disabled in experiment options.');
            end

            if experimentOptions.includeConditionalReference
                refCfg = mimo_default_config('reference');
                metrics.ConditionalReference = run_stage( ...
                    'Independent conditional BER reference', ...
                    @() validate_reference(outputDir,refCfg,mimo), ...
                    'Independent channel/pilot Monte Carlo reference and comparison.');
            else
                record_stage('Independent conditional BER reference','SKIPPED',0, ...
                    'Disabled in experiment options.');
            end

            if experimentOptions.includeBeamformingGain
                metrics.BeamformingGain = run_stage('Beamforming gain', ...
                    @() validate_gain(outputDir), ...
                    'Optional total receive-array gain study.');
            else
                record_stage('Beamforming gain','SKIPPED',0,'Disabled in experiment options.');
            end

            fixedCfg = mimo_default_config('fixed',mimoCfg);
            if experimentOptions.includeFixedPointSqnr
                sqnrBundle = run_stage( ...
                    'Fixed-point quantization SQNR', ...
                    @() run_sqnr(outputDir,fixedCfg), ...
                    'Optional quantization-only sweep; excludes channel and data noise.');
                metrics.FixedPointSQNR = sqnrBundle.Results;
                metrics.FixedPointSamples = sqnrBundle.Samples;
            else
                record_stage('Fixed-point quantization SQNR','SKIPPED',0, ...
                    'Disabled in experiment options.');
            end

            if experimentOptions.includeFixedPointMimo
                fixedBundle = run_stage('Fixed-point MIMO comparison', ...
                    @() validate_fixed_mimo(outputDir,fixedCfg,mimo), ...
                    'Optional common-input fixed-point comparison; float baseline is reused.');
                metrics.FixedPointMIMO = fixedBundle.Results;
                metrics.FixedPointEVM = fixedBundle.EVM;
                metrics.FixedPointAudit = fixedBundle.Audit;
            else
                record_stage('Fixed-point MIMO comparison','SKIPPED',0, ...
                    'Disabled in experiment options.');
            end

        case 'hil'
            bundle = run_stage('FPGA-in-the-loop MIMO BER and EVM simulation', ...
                @() run_mimo(outputDir,hilCfg), ...
                ['Full communication-model HIL; FPGA GM4X computes H''*H and ', ...
                'Hhat''*Hhat used for beamforming. BER/EVM and diagnostics ', ...
                'reuse the same frames.']);
            metrics.MIMO = bundle.MIMO;
            metrics.MIMO_EVM = bundle.EVM;
            metrics.MIMO_HILStats = bundle.RunStats;
            metrics.MIMO_CommunicationDiagnostics = ...
                bundle.CommunicationDiagnostics;
            metrics.FPGAValidation = run_stage( ...
                'Physical FPGA matrix and application validation', ...
                @() fpga_validation_run(outputDir,hilCfg), ...
                ['Runs paired perfect/estimated CSI accuracy and communication ', ...
                'validation using the physical FPGA; two transactions per realization.']);
            metrics.PerformanceBenchmark = run_stage( ...
                'Software and HIL timing benchmark', ...
                @() benchmark_mimo_operations(hilCfg,bundle.RunStats), ...
                'Separates host protocol calls and UART wire-time floor from end-to-end transaction latency.');

        case 'compare'
            % Force an identical, fixed bit budget in both runs. Both modes
            % reset to this seed and consume the same channel, pilot, bit, and
            % noise draws; the HIL path does not use MATLAB random numbers.
            comparisonCfg.targetErrors = comparisonCfg.maxBits+1;
            offlineCfg = comparisonCfg;
            offlineCfg.beamformerMode = 'offline';
            offlineBundle = run_stage('Offline comparison control', ...
                @() run_mimo(fullfile(outputDir,'offline'),offlineCfg), ...
                'Fixed-bit offline run using the comparison seed and SNR/budget settings.');
            hilCompareCfg = comparisonCfg;
            hilCompareCfg.beamformerMode = 'hil';
            hilBundle = run_stage('Physical FPGA HIL comparison run', ...
                @() run_mimo(fullfile(outputDir,'hil'),hilCompareCfg), ...
                'Same fixed bit budget and random seed as offline; requires the configured physical serial link.');
            metrics.MIMO = offlineBundle.MIMO;
            metrics.MIMO_EVM = offlineBundle.EVM;
            metrics.MIMO_RunStats = offlineBundle.RunStats;
            metrics.MIMO_HILStats = hilBundle.RunStats;
            metrics.MIMO_Comparison = run_stage('Offline versus HIL comparison', ...
                @() compare_offline_hil_results(offlineBundle.MIMO, ...
                offlineBundle.EVM,offlineBundle.RunStats,hilBundle.MIMO, ...
                hilBundle.EVM,hilBundle.RunStats), ...
                'Compares same-seed fixed-budget BER/EVM and phase-invariant projector/effective-gain errors.');
            write_comparison_artifacts(outputDir,metrics.MIMO_Comparison);
            metrics.PerformanceBenchmark = run_stage( ...
                'Software and HIL timing benchmark', ...
                @() benchmark_mimo_operations(hilCompareCfg,hilBundle.RunStats), ...
                'Reports software reference and full serial transaction latency; FPGA compute-only time is unavailable.');
    end

    totalWorkflowSeconds = toc(startClock);
    if isfield(metrics,'PerformanceBenchmark')
        metrics.PerformanceBenchmark.workflowRuntimeSeconds = totalWorkflowSeconds;
        workflowRow = strcmp(metrics.PerformanceBenchmark.metricTable.Metric, ...
            'Overall workflow runtime');
        metrics.PerformanceBenchmark.metricTable.Value(workflowRow) = totalWorkflowSeconds;
        write_benchmark_artifacts(outputDir,metrics.PerformanceBenchmark);
    end
    summary = make_summary('PASS','',totalWorkflowSeconds);
    write_run_summary(summary);
    fprintf('\nWorkflow passed in %.1f seconds. Summary: %s\n', ...
        summary.RuntimeSeconds,fullfile(outputDir,'run_summary.md'));
catch ME
    if ~isempty(currentStage)
        record_stage(currentStage,'FAIL',toc(stageClock),ME.message);
    end
    summary = make_summary('FAIL',ME.message,toc(startClock));
    write_run_summary(summary);
    if isempty(failureStage), failureStage = currentStage; end
    fprintf(2,'\nWorkflow failed in stage "%s": %s\n',failureStage,ME.message);
    rethrow(ME);
end

    function value = run_stage(name,callback,details)
        currentStage = name;
        stageClock = tic;
        try
            value = callback();
            record_stage(name,'PASS',toc(stageClock),details);
        catch stageError
            failureStage = name;
            record_stage(name,'FAIL',toc(stageClock),stageError.message);
            rethrow(stageError);
        end
    end

    function record_stage(name,status,seconds,details)
        stageNames{end+1,1} = name;
        stageStatuses{end+1,1} = status;
        stageSeconds(end+1,1) = seconds;
        stageDetails{end+1,1} = details;
        currentStage = '';
    end

    function S = make_summary(status,errorText,runtimeSeconds)
        stageTable = table(stageNames(:),stageStatuses(:),stageSeconds(:),stageDetails(:), ...
            'VariableNames',{'Stage','Status','RuntimeSeconds','Details'});
        S = struct('Mode',mode,'Status',status,'OutputDir',outputDir, ...
            'StartedAt',char(startedAt),'RuntimeSeconds',runtimeSeconds, ...
            'StageResults',stageTable,'Metrics',metrics, ...
            'Options',experimentOptions,'Error',errorText);
    end

    function write_run_summary(S)
        T = S.StageResults;
        writetable(T,fullfile(outputDir,'run_summary.csv'));
        save(fullfile(outputDir,'run_summary.mat'),'S','T');
        fid = fopen(fullfile(outputDir,'run_summary.md'),'w');
        assert(fid>=0,'Could not create run summary in %s.',outputDir);
        fileCleanup = onCleanup(@() fclose(fid));
        fprintf(fid,'# MATLAB workflow run: %s\n\n',S.Mode);
        fprintf(fid,'**Status:** %s  \n**Started:** %s  \n**Runtime:** %.1f seconds  \n', ...
            S.Status,S.StartedAt,S.RuntimeSeconds);
        fprintf(fid,'**Output directory:** `%s`\n\n',S.OutputDir);
        fprintf(fid,'## Stages\n\n| Stage | Status | Runtime (s) | Details |\n|---|---|---:|---|\n');
        for row=1:height(T)
            fprintf(fid,'| %s | %s | %.2f | %s |\n',T.Stage{row},T.Status{row}, ...
                T.RuntimeSeconds(row),T.Details{row});
        end
        write_metrics(fid,S.Metrics);
        fprintf(fid,'\n## Limitations\n\n');
        fprintf(fid,['Zero observed BER errors are finite observations over the listed tested bits; ', ...
            'they do not establish a true BER of zero. No interferers are modeled, so post-combiner ', ...
            'values are received SNR rather than SINR.\n\n']);
        fprintf(fid,['The fixed-point experiment quantizes selected boundaries while using ', ...
            'double-precision arithmetic between them. It is not a bit-accurate FPGA simulation.\n']);
        fprintf(fid,['The GM4X/GR4X response has no FPGA cycle counter. A serial transaction is end-to-end ', ...
            'and includes host protocol handling, UART transfer, device work, and scheduling; it is not ', ...
            'FPGA computation latency. No compute-only speedup is claimed.\n']);
        if any(strcmp(S.Mode,{'hil','compare'}))
            fprintf(fid,['This run performed serial hardware-in-the-loop transactions. ', ...
                'A successful summary confirms the FPGA Gram matrices matched the ', ...
                'RTL-matched Q4.12 reference for the transactions in this run.\n\n']);
        else
            fprintf(fid,'This run did not perform hardware or hardware-in-the-loop validation.\n\n');
        end
        if ~isempty(S.Error)
            fprintf(fid,'## Failure\n\n%s\n\n',S.Error);
        end
        fprintf(fid,'## Artifacts\n\n- [CSV run summary](run_summary.csv)\n- [MATLAB summary data](run_summary.mat)\n');
        fprintf(fid,'- Simulation output files, plots, and tables are in this directory.\n');
        if isfield(S.Metrics,'MIMO_CommunicationDiagnostics') && ...
                ~isempty(fieldnames(S.Metrics.MIMO_CommunicationDiagnostics))
            fprintf(fid,'- Same-run MIMO communication diagnostics: [metrics report](mimo_communication_metrics.md).\n');
        end
        if isfield(S.Metrics,'FPGAValidation')
            fprintf(fid,'- FPGA numerical/application validation: [report](fpga_validation/fpga_validation_report.md), [summary CSV](fpga_validation/matrix_accuracy_summary.csv), and [summary MAT](fpga_validation/fpga_validation_summary.mat).\n');
            fprintf(fid,'- Validation covered %d channel matrices and %d physical FPGA transactions.\n', ...
                S.Metrics.FPGAValidation.realizations,S.Metrics.FPGAValidation.physicalTransactions);
        end
        if isfield(S.Metrics,'PerformanceBenchmark')
            fprintf(fid,'- [Performance benchmark CSV](accelerator_benchmark.csv) and [MAT data](accelerator_benchmark.mat).\n');
        end
        if isfield(S.Metrics,'MIMO_Comparison')
            fprintf(fid,'- [Offline/HIL comparison CSV](offline_hil_comparison.csv) and [MAT data](offline_hil_comparison.mat).\n');
        end
        if strcmp(S.Mode,'full')
            fprintf(fid,'- Detailed validation report: [VALIDATION_REPORT.md](VALIDATION_REPORT.md)\n');
        end
    end
end

function bundle = run_mimo(outputDir,cfg)
[bundle.MIMO,bundle.EVM,bundle.RunStats,bundle.CommunicationDiagnostics] = ...
    mimo_beamforming_main(outputDir,cfg);
end

function bundle = run_sqnr(outputDir,cfg)
[bundle.Results,bundle.Samples] = fixed_point_quantization_sweep(outputDir,cfg);
end

function reference = validate_reference(outputDir,cfg,mimo)
reference = mimo_conditional_reference(outputDir,cfg);
assert(all(reference.PerfectSplitConverged) && all(reference.EstimatedSplitConverged), ...
    'Conditional reference did not pass its split-half convergence check.');
predictedP=reference.PerfectConditionalMean;
predictedE=reference.EstimatedConditionalMean;
stdP=reference.PerfectMCSE*sqrt(cfg.channels);
stdE=reference.EstimatedMCSE*sqrt(cfg.channels);
blocks=max(1,mimo.ChannelBlocks);
scaleP=sqrt(stdP.^2./blocks+predictedP.*(1-predictedP)./mimo.BitsPerfectCSI);
scaleE=sqrt(stdE.^2./blocks+predictedE.*(1-predictedE)./mimo.BitsEstimatedCSI);
zP=abs(mimo.BER_PerfectCSI-predictedP)./(scaleP+eps);
zE=abs(mimo.BER_EstimatedCSI-predictedE)./(scaleE+eps);
assert(all(zP<5) && all(zE<5), ...
    'Measured MIMO BER differs from the independent reference by 5 or more combined standard errors.');
end

function gain = validate_gain(outputDir)
gain=beamforming_gain_evaluation(outputDir);
baseline=strcmp(gain.Beamformer,'EqualPhaseBaseline');
meanNormalized=gain.MeanGainNormalizedByNr(baseline);
seNormalized=gain.StandardError(baseline)/4;
assert(abs(meanNormalized-1)<5*seNormalized, ...
    'Equal-phase gain did not agree with the normalized unit-mean reference.');
end

function bundle = validate_fixed_mimo(outputDir,cfg,baseline)
[bundle.Results,bundle.EVM,bundle.Audit]= ...
    fixed_point_mimo_evaluation(outputDir,cfg,baseline);
assert(isequal(bundle.Results.FloatErrorsPerfectCSI,baseline.ErrorsPerfectCSI) && ...
    isequal(bundle.Results.FloatErrorsEstimatedCSI,baseline.ErrorsEstimatedCSI) && ...
    isequal(bundle.Results.Bits,baseline.BitsPerfectCSI), ...
    'Fixed-point replay did not preserve the supplied common-random baseline.');
end

function options = merge_options(defaults,overrides)
options=defaults;
provided=fieldnames(overrides);
allowed=fieldnames(defaults);
for k=1:numel(provided)
    name=provided{k};
    assert(any(strcmp(name,allowed)),'main:UnknownOption', ...
        'Unknown experiment option: %s',name);
    options.(name)=overrides.(name);
end
end

function validate_experiment_options(options)
names=fieldnames(options);
for k=1:numel(names)
    value=options.(names{k});
    assert((islogical(value) || isnumeric(value)) && isscalar(value) && ...
        isfinite(double(value)) && any(double(value)==[0 1]), ...
        'main:InvalidOption','Experiment option %s must be true or false.',names{k});
    options.(names{k})=logical(value);
end
end

function runDir = make_run_directory(projectDir,mode)
runsDir=fullfile(projectDir,'results','runs');
if ~exist(runsDir,'dir'), mkdir(runsDir); end
stamp=char(datetime('now','Format','yyyyMMdd_HHmmss'));
base=fullfile(runsDir,[stamp '_' mode]);
runDir=base; suffix=1;
while exist(runDir,'dir')
    runDir=sprintf('%s_%02d',base,suffix); suffix=suffix+1;
end
mkdir(runDir);
end

function write_metrics(fid,metrics)
fprintf(fid,'\n## Key metrics\n\n');
if isfield(metrics,'MIMO')
    T=metrics.MIMO;
    fprintf(fid,'### MIMO BER\n\n| Eb/N0 (dB) | Perfect errors/bits | Perfect BER | Estimated errors/bits | Estimated BER |\n|---:|---:|---:|---:|---:|\n');
    for k=1:height(T)
        fprintf(fid,'| %.4g | %d/%d | %.7g | %d/%d | %.7g |\n', ...
            T.EbN0_dB(k),T.ErrorsPerfectCSI(k),T.BitsPerfectCSI(k), ...
            T.BER_PerfectCSI(k),T.ErrorsEstimatedCSI(k),T.BitsEstimatedCSI(k), ...
            T.BER_EstimatedCSI(k));
    end
    if any(T.ErrorsPerfectCSI==0) || any(T.ErrorsEstimatedCSI==0)
        fprintf(fid,['\nAt least one BER row has zero observed errors. Its listed value is ', ...
            '0/N for the finite tested sample; this is not evidence that true BER is zero.\n']);
    end
end
if isfield(metrics,'MIMO_EVM')
    T=metrics.MIMO_EVM;
    fprintf(fid,'\n### EVM\n\n| Eb/N0 (dB) | Perfect raw EVM (%%) | Perfect corrected EVM (%%) | Estimated raw EVM (%%) | Estimated corrected EVM (%%) |\n|---:|---:|---:|---:|---:|\n');
    for k=1:height(T)
        fprintf(fid,'| %.4g | %.5g | %.5g | %.5g | %.5g |\n',T.EbN0_dB(k), ...
            T.RawEVMPercent_PerfectCSI(k),T.CorrectedEVMPercent_PerfectCSI(k), ...
            T.RawEVMPercent_EstimatedCSI(k),T.CorrectedEVMPercent_EstimatedCSI(k));
    end
end
if isfield(metrics,'MIMO_RunStats') || isfield(metrics,'MIMO_HILStats')
    if isfield(metrics,'MIMO_HILStats')
        R=metrics.MIMO_HILStats;
    else
        R=metrics.MIMO_RunStats;
    end
    fprintf(fid,['\n### MIMO accelerator timing and comparison\n\n', ...
        '| Mode | Transport | Port | Blocks | Transactions | Serial transaction time (s) | ', ...
        'Mean transaction (s) | Eigen time (s) | MIMO loop time (s) | ', ...
        'Max error vs RTL | Max error vs double | Max Hermitian skew |\n', ...
        '|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|\n']);
    fprintf(fid,'| %s | %s | %s | %d | %d | %.6g | %.6g | %.6g | %.6g | %.6g | %.6g | %.6g |\n', ...
        R.beamformerMode,R.transportKind,R.serialPort,R.channelBlocks, ...
        R.hardwareTransactions,R.serialTransactionSeconds, ...
        R.meanSerialTransactionSeconds,R.eigendecompositionSeconds, ...
        R.simulationLoopSeconds,R.maxAbsGramErrorVsRtl,R.maxAbsGramErrorVsDouble, ...
        R.maxAbsGramSkew);
    fprintf(fid,'\nMIMO configuration: seed %d; SNR points %s dB; target %d errors; maximum %d bits per SNR; frame %d bits.\n', ...
        R.randomSeed,mat2str(R.EbN0_dB),R.targetErrors,R.maxBits,R.frameBits);
    if strcmp(R.transportKind,'serial')
        fprintf(fid,'Physical serial link: %s at %.0f baud.\n',R.serialPort,R.serialBaudRate);
    else
        fprintf(fid,'No physical serial link was used by this run.\n');
    end
    if isfield(metrics,'MIMO_HILStats')
        H=metrics.MIMO_HILStats;
        fprintf(fid,['\nHIL timing detail per transaction (seconds): request preparation %.6g, write call %.6g, ', ...
            'blocking response read %.6g, response validation/decode %.6g, estimated 8N1 wire floor %.6g. ', ...
            'The blocking read includes device work, response transfer, and host scheduling.\n'], ...
            H.requestPreparationSeconds/max(1,H.hardwareTransactions), ...
            H.serialWriteCallSeconds/max(1,H.hardwareTransactions), ...
            H.blockingResponseReadSeconds/max(1,H.hardwareTransactions), ...
            H.responseValidationDecodeSeconds/max(1,H.hardwareTransactions), ...
            H.estimatedMinimumUartWireSeconds/max(1,H.hardwareTransactions));
        fprintf(fid,'Phase-invariant HIL versus double Gram comparison: maximum projector gap %.6g; maximum effective-gain difference %.6g.\n', ...
            H.maxBeamformerProjectorGapVsDouble, ...
            H.maxEffectiveBeamformingGainDifferenceVsDouble);
    end
end
if isfield(metrics,'MIMO_Comparison')
    C=metrics.MIMO_Comparison;
    fprintf(fid,['\n### Offline versus HIL BER/EVM comparison\n\n', ...
        '| Eb/N0 (dB) | Bits | Offline BER perfect | HIL BER perfect | Offline BER estimated | HIL BER estimated | ', ...
        'Offline raw EVM P/E (%%) | HIL raw EVM P/E (%%) |\n', ...
        '|---:|---:|---:|---:|---:|---:|---:|---:|\n']);
    for k=1:height(C.Results)
        T=C.Results;
        fprintf(fid,'| %.4g | %d | %.7g | %.7g | %.7g | %.7g | %.5g / %.5g | %.5g / %.5g |\n', ...
            T.EbN0_dB(k),T.BitsOffline(k),T.BEROfflinePerfectCSI(k), ...
            T.BERHILPerfectCSI(k),T.BEROfflineEstimatedCSI(k), ...
            T.BERHILEstimatedCSI(k),T.RawEVMPercentOfflinePerfectCSI(k), ...
            T.RawEVMPercentOfflineEstimatedCSI(k),T.RawEVMPercentHILPerfectCSI(k), ...
            T.RawEVMPercentHILEstimatedCSI(k));
    end
    fprintf(fid,'\n%s\n',C.phaseCaveat);
end
if isfield(metrics,'PerformanceBenchmark')
    B=metrics.PerformanceBenchmark;
    fprintf(fid,'\n### Performance benchmark\n\n| Metric | Value | Units | Definition |\n|---|---:|---|---|\n');
    for k=1:height(B.metricTable)
        fprintf(fid,'| %s | %.8g | %s | %s |\n',B.metricTable.Metric{k}, ...
            B.metricTable.Value(k),B.metricTable.Units{k}, ...
            B.metricTable.Definition{k});
    end
end
if isfield(metrics,'BeamformingGain')
    T=metrics.BeamformingGain;
    fprintf(fid,'\n### Beamforming gain\n\n| Beamformer | Mean total gain | Mean gain / Nr | dB |\n|---|---:|---:|---:|\n');
    for k=1:height(T)
        fprintf(fid,'| %s | %.6g | %.6g | %.6g |\n',T.Beamformer{k}, ...
            T.MeanTotalGain(k),T.MeanGainNormalizedByNr(k),T.MeanNormalizedGain_dB(k));
    end
end
if isfield(metrics,'FixedPointSQNR')
    T=metrics.FixedPointSQNR;
    idx=T.FractionalBits==12;
    fprintf(fid,'\n### Fixed-point quantization-only SQNR at Q4.12\n\n| Signal | SQNR (dB) | Saturated components |\n|---|---:|---:|\n');
    for k=find(idx).'
        fprintf(fid,'| %s | %.6g | %d |\n',T.Category{k},T.SQNRdB(k),T.SaturationCount(k));
    end
end
if isfield(metrics,'FixedPointMIMO')
    T=metrics.FixedPointMIMO;
    fprintf(fid,['\n### Fixed-point MIMO BER comparison\n\n| Eb/N0 (dB) | Float perfect errors/bits | Float estimated errors/bits | ', ...
        'Q4.12 perfect errors/bits | Q4.12 estimated errors/bits |\n', ...
        '|---:|---:|---:|---:|---:|\n']);
    for k=1:height(T)
        fprintf(fid,'| %.4g | %d/%d (%.7g) | %d/%d (%.7g) | %d/%d (%.7g) | %d/%d (%.7g) |\n', ...
            T.EbN0_dB(k),T.FloatErrorsPerfectCSI(k),T.Bits(k),T.FloatBER_PerfectCSI(k), ...
            T.FloatErrorsEstimatedCSI(k),T.Bits(k),T.FloatBER_EstimatedCSI(k), ...
            T.FixedErrorsPerfectCSI(k),T.Bits(k),T.FixedBER_PerfectCSI(k), ...
            T.FixedErrorsEstimatedCSI(k),T.Bits(k),T.FixedBER_EstimatedCSI(k));
    end
    fprintf(fid,['\nQ4.12 tracked saturations and maximum absolute quantization error:\n\n', ...
        '| Eb/N0 (dB) | Symbols | Perfect SVD input | LS estimate | Beamformer | ', ...
        'Effective channel | Received samples | Equalized symbols | Max error |\n', ...
        '|---:|---:|---:|---:|---:|---:|---:|---:|---:|\n']);
    for k=1:height(T)
        fprintf(fid,'| %.4g | %d | %d | %d | %d | %d | %d | %d | %.7g |\n', ...
            T.EbN0_dB(k),T.Saturations_Symbols(k), ...
            T.Saturations_PerfectChannelInput(k),T.Saturations_ChannelEstimate(k), ...
            T.Saturations_Beamformer(k),T.Saturations_EffectiveChannel(k), ...
            T.Saturations_ReceivedSamples(k),T.Saturations_EqualizedSymbols(k), ...
            T.MaxQuantizationError(k));
    end
    if isfield(metrics,'FixedPointEVM')
        E=metrics.FixedPointEVM;
        fprintf(fid,['\nFixed-point EVM (percent):\n\n| Eb/N0 (dB) | Perfect raw/corrected | ', ...
            'Estimated raw/corrected |\n|---:|---:|---:|\n']);
        for k=1:height(E)
            fprintf(fid,'| %.4g | %.5g / %.5g | %.5g / %.5g |\n',E.EbN0_dB(k), ...
                E.RawEVMPercent_PerfectCSI(k),E.CorrectedEVMPercent_PerfectCSI(k), ...
                E.RawEVMPercent_EstimatedCSI(k),E.CorrectedEVMPercent_EstimatedCSI(k));
        end
    end
    fprintf(fid,['\nFixed-point saturation counts and maximum observed quantization error ', ...
        'per SNR are recorded in `fixed_point_mimo_ber.csv`.\n']);
    if isfield(metrics,'FixedPointAudit')
        A=metrics.FixedPointAudit;
        fprintf(fid,['\nPairing audit: physical channel shared = %d; pilot observation shared = %d; ', ...
            'bits shared = %d; per-case data noise shared = %d; physical propagation ', ...
            'channel quantized = %d.\n\nSelected Q4.12 boundaries:\n\n', ...
            '| Boundary | Enabled | Role |\n|---|---:|---|\n'], ...
            A.SharedPhysicalChannel,A.SharedPilotObservation,A.SharedTransmittedBits, ...
            A.SharedDataNoisePerCSIcase,A.PhysicalChannelQuantizedForPropagation);
        B=A.QuantizationBoundaries;
        for k=1:height(B)
            fprintf(fid,'| %s | %d | %s |\n',B.Boundary{k},B.Enabled(k),B.Role{k});
        end
    end
    fprintf(fid,['\nThe physical branch evaluates H*w*s+n using unquantized H; LS channel ', ...
        'estimation uses the shared pilot observation. Quantized values are ', ...
        'processed with MATLAB double precision between enabled boundaries, so ', ...
        'this is not a bit-accurate FPGA simulation.\n']);
end
if isfield(metrics,'SISO')
    T=metrics.SISO;
    fprintf(fid,'\n### SISO Rayleigh BER\n\n| Eb/N0 (dB) | Errors/bits | BER | Analytical BER |\n|---:|---:|---:|---:|\n');
    for k=1:height(T)
        fprintf(fid,'| %.4g | %d/%d | %.7g | %.7g |\n',T.EbN0_dB(k), ...
            T.Errors(k),T.Bits(k),T.BER(k),T.TheoryRayleighQPSK(k));
    end
end
end

function write_benchmark_artifacts(outputDir,benchmark)
writetable(benchmark.metricTable,fullfile(outputDir,'accelerator_benchmark.csv'));
save(fullfile(outputDir,'accelerator_benchmark.mat'),'benchmark');
end

function write_comparison_artifacts(outputDir,comparison)
writetable(comparison.Results,fullfile(outputDir,'offline_hil_comparison.csv'));
save(fullfile(outputDir,'offline_hil_comparison.mat'),'comparison');
end
