function validation = fpga_validation_run(outputDir,cfg)
%FPGA_VALIDATION_RUN Physical Q4.12 matrix and paired MIMO validation.
% Two real FPGA transactions are made for every independent H/Hhat pair.
if nargin<2 || isempty(cfg), cfg=mimo_default_config('mimo'); end
v=cfg.fpgaValidation; N=v.realizations; snr=cfg.EbN0_dB(:); nS=numel(snr);
assert(v.enabled && isscalar(N) && N>=1 && N==floor(N), ...
    'fpga_validation_run:Configuration','Enable validation and set positive integer realizations.');
if exist('serialport','file')==0 && exist('serialport','builtin')==0
    error('fpga_validation_run:SerialUnavailable','Physical FPGA validation requires serialport.');
end
fprintf('FPGA validation: %d channel matrices; %d physical transactions expected.\n',N,2*N);
link=serialport(char(cfg.serialPort),cfg.serialBaudRate,'DataBits',8,'Parity','none', ...
    'StopBits',1,'Timeout',cfg.serialTimeoutSeconds);
linkCleanup=onCleanup(@()delete(link)); flush(link);
oldRng=rng; rngCleanup=onCleanup(@()rng(oldRng)); rng(v.seed,'twister');
[X,pilotNoiseVar]=make_orthogonal_pilots(cfg.Nt,cfg.pilotSNR_dB);
maxP=zeros(N,1); maxE=maxP; relP=maxP; relE=maxP; alignP=maxP; alignE=maxP;
gapP=maxP; gapE=maxP; refGainP=maxP; fpgaGainP=maxP; refGainE=maxP; fpgaGainE=maxP;
gainDbP=nan(N,1); gainDbE=nan(N,1); absSumP=zeros(4); absSumE=zeros(4);
maxRtlError=0;
matrixData=nan(N,5); alignData=nan(N,7); gainData=nan(N,7);
Hset=complex(zeros(cfg.Nr,cfg.Nt,N)); HhatSet=Hset;
gramFpgaPerfect=complex(zeros(cfg.Nt,cfg.Nt,N)); gramFpgaEstimated=gramFpgaPerfect;
gramReferencePerfect=gramFpgaPerfect; gramReferenceEstimated=gramFpgaPerfect;
% Source index: 1 MATLAB reference, 2 FPGA; CSI index 1 perfect, 2 estimated.
errors=zeros(nS,2,2); bits=zeros(nS,2,2); evmEnergy=zeros(nS,2,2); refEnergy=zeros(nS,2,2);
bitsEach=max(2,2*floor(min(cfg.frameBits,cfg.maxBits/N)/2));
fprintf('FPGA validation: acquiring Gram matrices and comparing paired communication paths...\n');
for k=1:N
    H=rayleigh_channel(cfg.Nr,cfg.Nt);
    Np=sqrt(pilotNoiseVar/2)*(randn(cfg.Nr,cfg.Nt)+1i*randn(cfg.Nr,cfg.Nt));
    Hhat=ls_channel_estimate(H*X+Np,X); Gp=H'*H; Ge=Hhat'*Hhat;
    % Transaction/protocol failures propagate; there is no MATLAB fallback.
    Gfp=fpga_gram_hil(H',H,link); Gfe=fpga_gram_hil(Hhat',Hhat,link);
    GpRtl=gauss_matmul_rtl_reference(H',H); GeRtl=gauss_matmul_rtl_reference(Hhat',Hhat);
    rtlError=max([max(abs(Gfp(:)-GpRtl(:))),max(abs(Gfe(:)-GeRtl(:)))]);
    if rtlError~=0
        error('fpga_validation_run:RTLReferenceMismatch', ...
            'FPGA output differs from the RTL-matched Q4.12 reference by %.12g.',rtlError);
    end
    maxRtlError=max(maxRtlError,rtlError);
    Hset(:,:,k)=H; HhatSet(:,:,k)=Hhat;
    gramFpgaPerfect(:,:,k)=Gfp; gramFpgaEstimated(:,:,k)=Gfe;
    gramReferencePerfect(:,:,k)=Gp; gramReferenceEstimated(:,:,k)=Ge;
    metricP=fpga_gram_error_metrics(Gfp,Gp); metricE=fpga_gram_error_metrics(Gfe,Ge);
    ep=metricP.errorMatrix; ee=metricE.errorMatrix;
    maxP(k)=metricP.maxAbsoluteError; maxE(k)=metricE.maxAbsoluteError;
    relP(k)=metricP.relativeFrobeniusError; relE(k)=metricE.relativeFrobeniusError;
    absSumP=absSumP+abs(ep); absSumE=absSumE+abs(ee);
    wp=dominant_gram_beamformer(Gp); wfp=dominant_gram_beamformer((Gfp+Gfp')/2);
    we=dominant_gram_beamformer(Ge); wfe=dominant_gram_beamformer((Gfe+Gfe')/2);
    alignP(k)=phase_invariant_alignment(wp,wfp); alignE(k)=phase_invariant_alignment(we,wfe);
    gapP(k)=eigengap(Gp); gapE(k)=eigengap(Ge);
    gainP=compare_beamforming_gain(H,wp,wfp); gainE=compare_beamforming_gain(H,we,wfe);
    refGainP(k)=gainP.referenceGain; fpgaGainP(k)=gainP.fpgaGain; gainDbP(k)=gainP.difference_dB;
    refGainE(k)=gainE.referenceGain; fpgaGainE(k)=gainE.fpgaGain; gainDbE(k)=gainE.difference_dB;
    matrixData(k,:)=[k,maxP(k),relP(k),maxE(k),relE(k)];
    alignData(k,:)=[k,alignP(k),alignE(k),gapP(k),gapE(k), ...
        gapP(k)<v.nearRepeatedEigenvalueTolerance,gapE(k)<v.nearRepeatedEigenvalueTolerance];
    gainData(k,:)=[k,refGainP(k),fpgaGainP(k),gainDbP(k),refGainE(k),fpgaGainE(k),gainDbE(k)];
    nBits=bitsEach-mod(bitsEach,2); txBits=randi([0 1],nBits,1); s=qpsk_mod(txBits);
    for q=1:nS
        N0=1/(2*10^(snr(q)/10)); noise=sqrt(N0/2)*(randn(cfg.Nr,numel(s))+1i*randn(cfg.Nr,numel(s)));
        weights={wp,wfp,we,wfe};
        for csi=1:2
            for src=1:2
                idx=(csi-1)*2+src; w=weights{idx}; g=H*w;
                if csi==1, gRx=g; elseif src==1, gRx=Hhat*we; else, gRx=Hhat*wfe; end
                z=linear_equalize(gRx,g*s.'+noise); rx=qpsk_demod(z(:));
                errors(q,csi,src)=errors(q,csi,src)+sum(rx~=txBits);
                bits(q,csi,src)=bits(q,csi,src)+nBits;
                em=evm_metrics(s,z(:)); evmEnergy(q,csi,src)=evmEnergy(q,csi,src)+em.rawRms^2*sum(abs(s).^2);
                refEnergy(q,csi,src)=refEnergy(q,csi,src)+sum(abs(s).^2);
            end
        end
    end
    if mod(k,max(1,floor(N/20)))==0 || k==N, fprintf('  %d/%d channels, %d/%d transactions.\n',k,N,2*k,2*N); end
end
matrixTable=array2table(matrixData,'VariableNames',{'Realization','MaxAbsErrorPerfectCSI', ...
    'RelativeFrobeniusErrorPerfectCSI','MaxAbsErrorEstimatedCSI','RelativeFrobeniusErrorEstimatedCSI'});
alignTable=array2table(alignData,'VariableNames',{'Realization','AlignmentPerfectCSI', ...
    'AlignmentEstimatedCSI','DominantEigenvalueGapPerfectCSI','DominantEigenvalueGapEstimatedCSI', ...
    'IllConditionedPerfectCSI','IllConditionedEstimatedCSI'});
gainTable=array2table(gainData,'VariableNames',{'Realization','ReferenceGainPerfectCSI', ...
    'FPGAGainPerfectCSI','GainDifference_dB_PerfectCSI','ReferenceGainEstimatedCSI', ...
    'FPGAGainEstimatedCSI','GainDifference_dB_EstimatedCSI'});
summaryTable=table({'Perfect CSI';'Estimated CSI'},[mean(maxP);mean(maxE)],[std(maxP);std(maxE)], ...
    [max(maxP);max(maxE)], ...
    [mean(relP,'omitnan');mean(relE,'omitnan')],[median(relP,'omitnan');median(relE,'omitnan')], ...
    [std(relP,'omitnan');std(relE,'omitnan')],[min(relP,[],'omitnan');min(relE,[],'omitnan')], ...
    [max(relP,[],'omitnan');max(relE,[],'omitnan')],'VariableNames',{'CSI', ...
    'MeanMaximumAbsoluteError','StdMaximumAbsoluteError','MaximumAbsoluteError','MeanRelativeFrobeniusError', ...
    'MedianRelativeFrobeniusError','StdRelativeFrobeniusError','MinimumRelativeFrobeniusError', ...
    'MaximumRelativeFrobeniusError'});
alignmentSummary=table({'Perfect CSI';'Estimated CSI'},[mean(alignP);mean(alignE)], ...
    [median(alignP);median(alignE)],[std(alignP);std(alignE)],[min(alignP);min(alignE)], ...
    [max(alignP);max(alignE)],[max(1-alignP);max(1-alignE)], ...
    'VariableNames',{'CSI','MeanAlignment','MedianAlignment','StdAlignment', ...
    'MinimumAlignment','MaximumAlignment','MaximumAlignmentError'});
gainDiffSummary=table({'Perfect CSI';'Estimated CSI'},[mean(gainDbP,'omitnan');mean(gainDbE,'omitnan')], ...
    [median(gainDbP,'omitnan');median(gainDbE,'omitnan')],[std(gainDbP,'omitnan');std(gainDbE,'omitnan')], ...
    [min(gainDbP,[],'omitnan');min(gainDbE,[],'omitnan')], ...
    [max(gainDbP,[],'omitnan');max(gainDbE,[],'omitnan')], ...
    'VariableNames',{'CSI','MeanGainDifference_dB','MedianGainDifference_dB', ...
    'StdGainDifference_dB','MinimumGainDifference_dB','MaximumGainDifference_dB'});
ber=zeros(nS,4); evm=zeros(nS,4); pathNames={'MATLAB reference + perfect CSI';'FPGA + perfect CSI'; ...
    'MATLAB reference + estimated CSI';'FPGA + estimated CSI'};
rows=cell(nS*4,1); row=0;
for q=1:nS
    for csi=1:2
      for src=1:2
        j=(csi-1)*2+src; ber(q,j)=errors(q,csi,src)/bits(q,csi,src);
        evm(q,j)=100*sqrt(evmEnergy(q,csi,src)/refEnergy(q,csi,src)); row=row+1;
        rows{row}={snr(q),pathNames{j},errors(q,csi,src),bits(q,csi,src),ber(q,j),evm(q,j)};
      end
    end
end
comm=cell2table(vertcat(rows{:}),'VariableNames',{'EbN0_dB','Path','Errors','Bits','BER','EVMPercent'});
comm.BERDifferenceVsMATLAB=zeros(height(comm),1); comm.EVMDifferencePercentVsMATLAB=zeros(height(comm),1);
for q=1:nS
    for csi=1:2
        a=(q-1)*4+(csi-1)*2+1; b=a+1;
        comm.BERDifferenceVsMATLAB(b)=comm.BER(b)-comm.BER(a);
        comm.EVMDifferencePercentVsMATLAB(b)=comm.EVMPercent(b)-comm.EVMPercent(a);
    end
end
out=fullfile(outputDir,'fpga_validation'); if ~exist(out,'dir'), mkdir(out); end
artifactSpec=required_artifacts(N,nS);
try
    writetable(matrixTable,fullfile(out,'matrix_accuracy_per_realization.csv'));
    writetable(summaryTable,fullfile(out,'matrix_accuracy_summary.csv'));
    writetable(alignTable,fullfile(out,'beamforming_alignment.csv'));
    writetable(gainTable,fullfile(out,'beamforming_gain.csv'));
    writetable(comm,fullfile(out,'ber_comparison.csv'));
    writetable(comm(:,{'EbN0_dB','Path','Errors','Bits','EVMPercent','EVMDifferencePercentVsMATLAB'}), ...
        fullfile(out,'evm_comparison.csv'));
    make_heat(abs(Gfp-Gp),out,'matrix_error_heatmap_perfect.png','Representative perfect CSI absolute matrix error');
    make_heat(abs(Gfe-Ge),out,'matrix_error_heatmap_estimated.png','Representative estimated CSI absolute matrix error');
    make_heat((absSumP+absSumE)/(2*N),out,'matrix_error_heatmap_mean.png','Mean absolute matrix error across CSI modes');
    plot_alignment(alignP,alignE,out);
    plot_gain(refGainP,fpgaGainP,refGainE,fpgaGainE,gainDbP,gainDbE,out);
    plot_comm(snr,ber,evm,pathNames,out);
metadata=struct('configuration',cfg,'seed',v.seed,'realizations',N,'physicalTransactions',2*N, ...
    'relativeErrorNearZeroHandling','NaN when reference Frobenius norm <= 1e-12', ...
    'berErrors',errors,'berBits',bits,'ber',ber,'evmPercent',evm,'matrixAbsMean',(absSumP+absSumE)/(2*N), ...
    'maximumAbsoluteErrorVsRTLQ412',maxRtlError, ...
    'alignmentPerfect',alignP,'alignmentEstimated',alignE,'gainDifferencePerfect_dB',gainDbP, ...
    'gainDifferenceEstimated_dB',gainDbE,'maximumAbsoluteErrorPerfect',maxP,'maximumAbsoluteErrorEstimated',maxE, ...
    'relativeErrorPerfect',relP,'relativeErrorEstimated',relE);
save(fullfile(out,'fpga_validation_summary.mat'),'metadata','matrixTable','summaryTable','alignTable','gainTable','comm', ...
    'alignmentSummary','gainDiffSummary','Hset','HhatSet','gramFpgaPerfect','gramFpgaEstimated', ...
    'gramReferencePerfect','gramReferenceEstimated');
catch generationError
    artifactIssues=audit_artifacts(out,artifactSpec,false,'');
    artifactIssues=[{sprintf('Artifact generation raised %s: %s', ...
        generationError.identifier,generationError.message)};artifactIssues(:)];
    write_failure_report(out,cfg,v,artifactIssues);
    error('fpga_validation_run:ArtifactGenerationFailed', ...
        'Validation artifact generation failed: %s',strjoin(artifactIssues,' | '));
end
validation=struct('directory',out,'realizations',N,'physicalTransactions',2*N,'matrixSummary',summaryTable, ...
    'matrixAccuracy',matrixTable,'alignment',alignTable,'gain',gainTable,'communication',comm, ...
    'alignmentSummary',alignmentSummary,'gainDiffSummary',gainDiffSummary, ...
    'maximumAbsoluteErrorVsRTLQ412',maxRtlError,'status','INCOMPLETE');
artifactIssues=audit_artifacts(out,artifactSpec,false,'');
if ~isempty(artifactIssues)
    validation.status='FAILED';
    write_report_guarded(out,validation,v.seed,cfg,'FAILED',artifactIssues);
    error('fpga_validation_run:ArtifactValidationFailed', ...
        'Validation artifacts are incomplete: %s',strjoin(artifactIssues,' | '));
end
% The report itself is first written as INCOMPLETE, checked, then finalized.
write_report_guarded(out,validation,v.seed,cfg,'INCOMPLETE',{});
artifactIssues=audit_artifacts(out,artifactSpec,true,'INCOMPLETE');
if ~isempty(artifactIssues)
    validation.status='FAILED';
    artifactIssues=[{'Preliminary Markdown report failed its inventory check.'};artifactIssues(:)];
    write_report_guarded(out,validation,v.seed,cfg,'FAILED',artifactIssues);
    error('fpga_validation_run:ArtifactValidationFailed', ...
        'Validation artifacts are incomplete: %s',strjoin(artifactIssues,' | '));
end
validation.status='PASS';
write_report_guarded(out,validation,v.seed,cfg,'PASS',{});
artifactIssues=audit_artifacts(out,artifactSpec,true,'PASS');
if ~isempty(artifactIssues)
    validation.status='FAILED';
    artifactIssues=[{'Final Markdown report failed its inventory check.'};artifactIssues(:)];
    write_report_guarded(out,validation,v.seed,cfg,'FAILED',artifactIssues);
    error('fpga_validation_run:ArtifactValidationFailed', ...
        'Validation artifacts are incomplete: %s',strjoin(artifactIssues,' | '));
end
end

function spec=required_artifacts(N,nS)
spec=struct('name',{},'kind',{},'headers',{},'minRows',{});
spec(end+1)=artifact('matrix_accuracy_per_realization.csv','csv', ...
    {'Realization','MaxAbsErrorPerfectCSI','RelativeFrobeniusErrorPerfectCSI', ...
    'MaxAbsErrorEstimatedCSI','RelativeFrobeniusErrorEstimatedCSI'},N);
spec(end+1)=artifact('matrix_accuracy_summary.csv','csv', ...
    {'CSI','MeanMaximumAbsoluteError','StdMaximumAbsoluteError','MaximumAbsoluteError', ...
    'MeanRelativeFrobeniusError','MedianRelativeFrobeniusError','StdRelativeFrobeniusError', ...
    'MinimumRelativeFrobeniusError','MaximumRelativeFrobeniusError'},2);
spec(end+1)=artifact('beamforming_alignment.csv','csv', ...
    {'Realization','AlignmentPerfectCSI','AlignmentEstimatedCSI', ...
    'DominantEigenvalueGapPerfectCSI','DominantEigenvalueGapEstimatedCSI', ...
    'IllConditionedPerfectCSI','IllConditionedEstimatedCSI'},N);
spec(end+1)=artifact('beamforming_gain.csv','csv', ...
    {'Realization','ReferenceGainPerfectCSI','FPGAGainPerfectCSI', ...
    'GainDifference_dB_PerfectCSI','ReferenceGainEstimatedCSI','FPGAGainEstimatedCSI', ...
    'GainDifference_dB_EstimatedCSI'},N);
spec(end+1)=artifact('ber_comparison.csv','csv', ...
    {'EbN0_dB','Path','Errors','Bits','BER','EVMPercent', ...
    'BERDifferenceVsMATLAB','EVMDifferencePercentVsMATLAB'},4*nS);
spec(end+1)=artifact('evm_comparison.csv','csv', ...
    {'EbN0_dB','Path','Errors','Bits','EVMPercent','EVMDifferencePercentVsMATLAB'},4*nS);
plotNames={'matrix_error_heatmap_perfect.png','matrix_error_heatmap_estimated.png', ...
    'matrix_error_heatmap_mean.png','beamforming_alignment_distribution.png', ...
    'beamforming_alignment_per_realization.png','beamforming_gain_comparison.png', ...
    'beamforming_gain_difference.png','beamforming_gain_difference_per_realization.png', ...
    'ber_matlab_vs_fpga.png','evm_matlab_vs_fpga.png'};
plotSpecs=repmat(artifact('','file',{},0),1,numel(plotNames));
for k=1:numel(plotNames), plotSpecs(k)=artifact(plotNames{k},'file',{},0); end
spec=[spec plotSpecs];
spec(end+1)=artifact('fpga_validation_summary.mat','mat',{},0);
spec(end+1)=artifact('fpga_validation_report.md','report',{},0);
end

function item=artifact(name,kind,headers,minRows)
item=struct('name',name,'kind',kind,'headers',{headers},'minRows',minRows);
end

function issues=audit_artifacts(out,spec,includeReport,expectedReportStatus)
issues={};
for k=1:numel(spec)
    item=spec(k);
    if strcmp(item.kind,'report') && ~includeReport, continue; end
    p=fullfile(out,item.name);
    if exist(p,'file')~=2
        issues{end+1,1}=sprintf('%s: missing',item.name); %#ok<AGROW>
        continue;
    end
    d=dir(p);
    if isempty(d) || d.bytes<=0
        issues{end+1,1}=sprintf('%s: empty',item.name); %#ok<AGROW>
        continue;
    end
    try
        switch item.kind
            case 'csv'
                T=readtable(p,'VariableNamingRule','preserve');
                if ~isequal(T.Properties.VariableNames,item.headers)
                    issues{end+1,1}=sprintf('%s: malformed headers (expected %s; got %s)', ...
                        item.name,strjoin(item.headers,','),strjoin(T.Properties.VariableNames,',')); %#ok<AGROW>
                end
                if height(T)<item.minRows
                    issues{end+1,1}=sprintf('%s: incomplete row count (expected at least %d; got %d)', ...
                        item.name,item.minRows,height(T)); %#ok<AGROW>
                end
                validate_csv_data(T,item.name);
            case 'mat'
                validate_mat_summary(p);
            case 'report'
                content=fileread(p);
                marker=sprintf('Status: **%s**.',expectedReportStatus);
                if ~contains(content,marker)
                    issues{end+1,1}=sprintf('%s: status marker missing or incorrect (expected %s)', ...
                        item.name,expectedReportStatus); %#ok<AGROW>
                end
            otherwise
                % File artifacts are checked for existence and nonzero length.
        end
    catch ME
        issues{end+1,1}=sprintf('%s: malformed or unreadable (%s: %s)', ...
            item.name,ME.identifier,ME.message); %#ok<AGROW>
    end
end
end

function validate_mat_summary(p)
loaded=load(p);
required={'metadata','matrixTable','summaryTable','alignTable','gainTable','comm', ...
    'alignmentSummary','gainDiffSummary','Hset','HhatSet','gramFpgaPerfect', ...
    'gramFpgaEstimated','gramReferencePerfect','gramReferenceEstimated'};
missing=setdiff(required,fieldnames(loaded));
if ~isempty(missing)
    error('fpga_validation_run:MATMissingVariables','Missing variables: %s',strjoin(missing,','));
end
m=loaded.metadata; fields={'configuration','seed','realizations','physicalTransactions', ...
    'berErrors','berBits','ber','evmPercent','maximumAbsoluteErrorVsRTLQ412', ...
    'maximumAbsoluteErrorPerfect','maximumAbsoluteErrorEstimated', ...
    'relativeErrorPerfect','relativeErrorEstimated','alignmentPerfect', ...
    'alignmentEstimated','gainDifferencePerfect_dB','gainDifferenceEstimated_dB'};
if ~isstruct(m) || ~all(isfield(m,fields))
    error('fpga_validation_run:MATMetadata','Summary metadata is missing required fields.');
end
N=m.realizations; nS=numel(m.configuration.EbN0_dB);
if m.physicalTransactions~=2*N || m.seed~=m.configuration.fpgaValidation.seed || ...
        height(loaded.matrixTable)~=N || height(loaded.alignTable)~=N || ...
        height(loaded.gainTable)~=N || height(loaded.summaryTable)~=2 || ...
        height(loaded.alignmentSummary)~=2 || height(loaded.gainDiffSummary)~=2 || ...
        height(loaded.comm)~=4*nS
    error('fpga_validation_run:MATCounts','Summary counts or transaction metadata are inconsistent.');
end
if size(loaded.Hset,1)~=4 || size(loaded.Hset,2)~=4 || size(loaded.Hset,3)~=N || ...
        size(loaded.HhatSet,1)~=4 || size(loaded.HhatSet,2)~=4 || size(loaded.HhatSet,3)~=N || ...
        size(loaded.gramFpgaPerfect,1)~=4 || size(loaded.gramFpgaPerfect,2)~=4 || size(loaded.gramFpgaPerfect,3)~=N || ...
        size(loaded.gramFpgaEstimated,1)~=4 || size(loaded.gramFpgaEstimated,2)~=4 || size(loaded.gramFpgaEstimated,3)~=N || ...
        size(loaded.gramReferencePerfect,1)~=4 || size(loaded.gramReferencePerfect,2)~=4 || size(loaded.gramReferencePerfect,3)~=N || ...
        size(loaded.gramReferenceEstimated,1)~=4 || size(loaded.gramReferenceEstimated,2)~=4 || size(loaded.gramReferenceEstimated,3)~=N
    error('fpga_validation_run:MATArraySizes','Underlying channel/Gram arrays have incorrect dimensions.');
end
if ~isequal(size(m.ber),[nS 4]) || ~isequal(size(m.evmPercent),[nS 4]) || ...
        ~isequal(size(m.berErrors),[nS 2 2]) || ~isequal(size(m.berBits),[nS 2 2]) || ...
        numel(m.maximumAbsoluteErrorPerfect)~=N || numel(m.maximumAbsoluteErrorEstimated)~=N || ...
        numel(m.relativeErrorPerfect)~=N || numel(m.relativeErrorEstimated)~=N || ...
        numel(m.alignmentPerfect)~=N || numel(m.alignmentEstimated)~=N || ...
        numel(m.gainDifferencePerfect_dB)~=N || numel(m.gainDifferenceEstimated_dB)~=N || ...
        any(~isfinite(m.ber(:))) || any(m.ber(:)<0 | m.ber(:)>1) || ...
        any(~isfinite(m.evmPercent(:))) || any(m.evmPercent(:)<0) || ...
        any(~isfinite(m.maximumAbsoluteErrorPerfect(:))) || ...
        any(~isfinite(m.maximumAbsoluteErrorEstimated(:))) || ...
        any(~isfinite(m.alignmentPerfect(:))) || any(~isfinite(m.alignmentEstimated(:))) || ...
        any(m.alignmentPerfect(:)<0 | m.alignmentPerfect(:)>1) || ...
        any(m.alignmentEstimated(:)<0 | m.alignmentEstimated(:)>1) || ...
        any(~isfinite(real(loaded.Hset(:)))) || any(~isfinite(imag(loaded.Hset(:)))) || ...
        any(~isfinite(real(loaded.HhatSet(:)))) || any(~isfinite(imag(loaded.HhatSet(:)))) || ...
        any(~isfinite(real(loaded.gramFpgaPerfect(:)))) || any(~isfinite(imag(loaded.gramFpgaPerfect(:)))) || ...
        any(~isfinite(real(loaded.gramFpgaEstimated(:)))) || any(~isfinite(imag(loaded.gramFpgaEstimated(:)))) || ...
        any(~isfinite(real(loaded.gramReferencePerfect(:)))) || any(~isfinite(imag(loaded.gramReferencePerfect(:)))) || ...
        any(~isfinite(real(loaded.gramReferenceEstimated(:)))) || any(~isfinite(imag(loaded.gramReferenceEstimated(:)))) || ...
        any(~isfinite(loaded.alignmentSummary.MeanAlignment)) || ...
        any(~isfinite(loaded.gainDiffSummary.MeanGainDifference_dB) & ...
            ~isnan(loaded.gainDiffSummary.MeanGainDifference_dB)) || ...
        m.maximumAbsoluteErrorVsRTLQ412~=0
    error('fpga_validation_run:MATNumericalData','MAT summary numerical results are missing, malformed, or nonfinite.');
end
end

function validate_csv_data(T,fileName)
for j=1:width(T)
    name=T.Properties.VariableNames{j}; values=T.(name);
    if isnumeric(values) || islogical(values)
        if any(isinf(double(values(:))))
            error('fpga_validation_run:CSVInfinite','Column %s contains Inf values.',name);
        end
        allowNaN=contains(name,'RelativeFrobenius') || contains(name,'GainDifference');
        if ~allowNaN && any(isnan(double(values(:))))
            error('fpga_validation_run:CSVNaN','Column %s contains unexpected NaN values.',name);
        end
    elseif any(strcmp(name,{'CSI','Path'}))
        if isstring(values) && any(ismissing(values))
            error('fpga_validation_run:CSVText','Column %s contains missing text.',name);
        end
    else
        error('fpga_validation_run:CSVType','Column %s has unexpected nonnumeric type in %s.',name,fileName);
    end
end
end

function write_failure_report(out,cfg,v,issues)
try
    p=fullfile(out,'fpga_validation_report.md'); fid=fopen(p,'w');
    if fid<0, return; end
    cleaner=onCleanup(@()fclose(fid));
    fprintf(fid,'# FPGA matrix accuracy and MIMO validation\n\nStatus: **FAILED**. Validation did not complete its artifact checks.\n\nSeed `%d`; configured channel matrices `%d`; expected physical transactions `%d`; pilot SNR %.5g dB; data Eb/N0 `%s` dB.\n\n## Missing or invalid artifacts\n\n', ...
        v.seed,v.realizations,2*v.realizations,cfg.pilotSNR_dB,mat2str(cfg.EbN0_dB));
    for k=1:numel(issues), fprintf(fid,'- %s\n',issues{k}); end
catch
    % The propagated main workflow error still carries the complete issue list.
end
end

function write_report_guarded(out,v,seed,cfg,status,issues)
try
    write_fpga_validation_report(out,v,seed,cfg,status,issues);
catch reportError
    reportIssues=[issues(:);{sprintf('fpga_validation_report.md: writing %s report failed (%s: %s)', ...
        status,reportError.identifier,reportError.message)}];
    write_failure_report(out,cfg,cfg.fpgaValidation,reportIssues);
    error('fpga_validation_run:ReportGenerationFailed', ...
        'Validation report generation failed: %s',strjoin(reportIssues,' | '));
end
end

function g=eigengap(G)
d=sort(real(eig((G+G')/2)),'descend'); g=(d(1)-d(2))/max(abs(d(1)),eps);
end
function make_heat(A,out,name,ttl)
f=figure('Visible','off'); imagesc(1:4,1:4,A); axis image; set(gca,'YDir','normal'); xticks(1:4); yticks(1:4); xlabel('Matrix column'); ylabel('Matrix row'); c=colorbar; c.Label.String='Absolute error (matrix units)'; title(ttl); exportgraphics(f,fullfile(out,name),'Resolution',150); close(f);
end
function plot_alignment(a,b,out)
f=figure('Visible','off'); histogram(a,0:.01:1,'DisplayName','Perfect CSI'); hold on; histogram(b,0:.01:1,'DisplayName','Estimated CSI'); grid on; xlabel('|w_{ref}^H w_{FPGA}|'); ylabel('Realizations'); legend; title('Phase-invariant beamformer alignment'); exportgraphics(f,fullfile(out,'beamforming_alignment_distribution.png')); close(f);
f=figure('Visible','off'); plot(a,'DisplayName','Perfect CSI'); hold on; plot(b,'DisplayName','Estimated CSI'); ylim([0 1.02]); grid on; xlabel('Channel realization'); ylabel('Alignment'); legend; title('Alignment per realization'); exportgraphics(f,fullfile(out,'beamforming_alignment_per_realization.png')); close(f);
end
function plot_gain(a,b,c,d,x,y,out)
f=figure('Visible','off'); plot(a,b,'.','DisplayName','Perfect CSI'); hold on; plot(c,d,'.','DisplayName','Estimated CSI'); lim=max([a;b;c;d]); plot([0 lim],[0 lim],'k--'); grid on; axis square; xlabel('MATLAB gain ||H w||^2'); ylabel('FPGA gain ||H w||^2'); legend; title('Beamforming gain comparison'); exportgraphics(f,fullfile(out,'beamforming_gain_comparison.png')); close(f);
f=figure('Visible','off'); histogram(x,'DisplayName','Perfect CSI'); hold on; histogram(y,'DisplayName','Estimated CSI'); grid on; xlabel('Gain difference (dB)'); ylabel('Realizations'); legend; title('Beamforming gain difference'); exportgraphics(f,fullfile(out,'beamforming_gain_difference.png')); close(f);
f=figure('Visible','off'); plot(x,'DisplayName','Perfect CSI'); hold on; plot(y,'DisplayName','Estimated CSI'); grid on; xlabel('Channel realization'); ylabel('FPGA minus MATLAB gain (dB)'); legend; title('Gain difference per realization'); exportgraphics(f,fullfile(out,'beamforming_gain_difference_per_realization.png')); close(f);
end
function plot_comm(snr,ber,evm,names,out)
f=figure('Visible','off'); hold on; for k=1:4, ix=ber(:,k)>0; semilogy(snr(ix),ber(ix,k),'-o','DisplayName',names{k}); end; grid on; xlabel('Data E_b/N_0 (dB)'); ylabel('Measured BER (zero-error points omitted)'); legend('Location','best'); title('BER: MATLAB reference and FPGA processing'); exportgraphics(f,fullfile(out,'ber_matlab_vs_fpga.png')); close(f);
f=figure('Visible','off'); hold on; for k=1:4, plot(snr,evm(:,k),'-o','DisplayName',names{k}); end; grid on; xlabel('Data E_b/N_0 (dB)'); ylabel('RMS EVM (%)'); legend('Location','best'); title('EVM: MATLAB reference and FPGA processing'); exportgraphics(f,fullfile(out,'evm_matlab_vs_fpga.png')); close(f);
end
