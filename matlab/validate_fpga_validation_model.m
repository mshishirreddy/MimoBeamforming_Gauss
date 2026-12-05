function checks = validate_fpga_validation_model()
%VALIDATE_FPGA_VALIDATION_MODEL Software-only tests for FPGA validation math.
tests=cell(0,2);
G=[2+1i, 0.2-0.4i;0.1+0.3i,1.2-0.2i]; Q=G+[1e-3-2e-3i,-3e-3i;1e-3,2e-3+1e-3i];
m=fpga_gram_error_metrics(Q,G);
E=Q-G; assert(abs(m.maxAbsoluteError-max(abs(E(:))))<eps);
tests(end+1,:)={'complex matrix error metrics','Complex errors and Frobenius relative error match direct calculations.'};
z=fpga_gram_error_metrics(zeros(2),zeros(2)); assert(isnan(z.relativeFrobeniusError) && z.maxAbsoluteError==0);
tests(end+1,:)={'zero reference norm','Near-zero reference norm yields NaN relative error without division by zero.'};
w=[1+2i;2-1i;0.5i]; phase=exp(1i*1.234); align=phase_invariant_alignment(w,phase*w);
assert(abs(align-1)<1e-14);
tests(end+1,:)={'global phase invariance','Alignment remains one after arbitrary complex phase rotation.'};
H=[1+1i,2;3i,-1+2i]; wr=[1;1i]/sqrt(2); wf=exp(1i*.73)*wr;
g=compare_beamforming_gain(H,wr,wf); assert(abs(g.difference_dB)<1e-12 && abs(g.referenceGain-norm(H*wr)^2)<eps);
tests(end+1,:)={'same-channel beamforming gain','Phase-rotated beamformer has identical gain evaluated against the same complex channel.'};
old=rng; restore=onCleanup(@()rng(old)); rng(240526,'twister');
bitsA=randi([0 1],2048,1); noiseA=randn(4,1024)+1i*randn(4,1024);
rng(240526,'twister'); bitsB=randi([0 1],2048,1); noiseB=randn(4,1024)+1i*randn(4,1024);
assert(isequal(bitsA,bitsB) && isequal(noiseA,noiseB));
tests(end+1,:)={'paired random inputs','Fixed seed recreates bit and complex noise vectors exactly for both paths.'};
cfg=mimo_default_config('mimo'); assert(cfg.fpgaValidation.enabled && cfg.fpgaValidation.realizations>=1000);
assert(2*cfg.fpgaValidation.realizations==2000);
tests(end+1,:)={'default validation budget and transaction count','Default enables 1000 channel matrices and counts two physical products per matrix.'};
source=fileread('main.m'); assert(contains(source,'fpga_validation_run(outputDir,hilCfg)'));
artifacts=fileread('fpga_validation_run.m');
required={'matrix_accuracy_per_realization.csv','matrix_accuracy_summary.csv', ...
    'beamforming_alignment.csv','beamforming_gain.csv','ber_comparison.csv', ...
    'evm_comparison.csv','fpga_validation_report.md','fpga_validation_summary.mat', ...
    'matrix_error_heatmap_perfect.png','ber_matlab_vs_fpga.png'};
for k=1:numel(required), assert(contains(artifacts,required{k}),'Missing declared artifact %s.',required{k}); end
tests(end+1,:)={'HIL integration and artifact declarations','Physical main path and required CSV, plot and report artifacts are declared.'};
failed=false;
try
    fpga_gram_hil(eye(4),eye(4),@fail_exchange);
catch ME
    failed=strcmp(ME.identifier,'validate_fpga_validation_model:InjectedFailure');
end
assert(failed,'A failed FPGA exchange was not propagated.');
tests(end+1,:)={'FPGA transaction failure propagation','Injected communication failure propagates; no MATLAB-output substitution occurs.'};
cfg=mimo_default_config('mimo');
summary=table({'Perfect CSI';'Estimated CSI'},zeros(2,1),zeros(2,1),zeros(2,1), ...
    'VariableNames',{'CSI','MeanMaximumAbsoluteError','StdMaximumAbsoluteError','MaximumAbsoluteError'});
summary.MeanRelativeFrobeniusError=zeros(2,1); summary.MedianRelativeFrobeniusError=zeros(2,1);
summary.StdRelativeFrobeniusError=zeros(2,1); summary.MinimumRelativeFrobeniusError=zeros(2,1);
summary.MaximumRelativeFrobeniusError=zeros(2,1);
alignment=table({'Perfect CSI';'Estimated CSI'},ones(2,1),ones(2,1),zeros(2,1), ...
    zeros(2,1),ones(2,1),zeros(2,1),'VariableNames',{'CSI','MeanAlignment', ...
    'MedianAlignment','StdAlignment','MinimumAlignment','MaximumAlignment','MaximumAlignmentError'});
gainSummary=table({'Perfect CSI';'Estimated CSI'},zeros(2,1),zeros(2,1),zeros(2,1), ...
    zeros(2,1),zeros(2,1),'VariableNames',{'CSI','MeanGainDifference_dB', ...
    'MedianGainDifference_dB','StdGainDifference_dB','MinimumGainDifference_dB', ...
    'MaximumGainDifference_dB'});
paths={'MATLAB reference + perfect CSI';'FPGA + perfect CSI'; ...
    'MATLAB reference + estimated CSI';'FPGA + estimated CSI'};
communication=table(zeros(4,1),paths,zeros(4,1),ones(4,1),zeros(4,1), ...
    zeros(4,1),zeros(4,1),zeros(4,1),'VariableNames',{'EbN0_dB','Path','Errors', ...
    'Bits','BER','EVMPercent','BERDifferenceVsMATLAB','EVMDifferencePercentVsMATLAB'});
reportData=struct('realizations',1,'physicalTransactions',2,'matrixSummary',summary, ...
    'alignmentSummary',alignment,'gainDiffSummary',gainSummary,'communication',communication, ...
    'maximumAbsoluteErrorVsRTLQ412',0);
reportDir=tempname; mkdir(reportDir);
write_fpga_validation_report(reportDir,reportData,cfg.seed,cfg,'INCOMPLETE',{});
reportText=fileread(fullfile(reportDir,'fpga_validation_report.md'));
assert(contains(reportText,'Status: **INCOMPLETE**.') && ...
    contains(reportText,'maximum absolute error 0'));
tests(end+1,:)={'Validation report writer','Report renders the RTL error and preserves a non-PASS status before final inventory approval.'};
checks=cell2table(tests,'VariableNames',{'Test','Details'});
end
function response=fail_exchange(~)
response=[]; %#ok<NASGU>
error('validate_fpga_validation_model:InjectedFailure','Injected transport failure.');
end
