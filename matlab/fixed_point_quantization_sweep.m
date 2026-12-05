function [results, samples] = fixed_point_quantization_sweep(outputDir, cfg)
%FIXED_POINT_QUANTIZATION_SWEEP Quantization-only SQNR study (no channel noise).
% Samples use identical values at every fractional precision. This module is
% intentionally isolated from the floating-point BER random stream.
if nargin<1, outputDir=''; end
if nargin<2 || isempty(cfg), cfg=struct(); end
cfg=mimo_default_config('fixed',cfg);
oldRng=rng; rngCleanup=onCleanup(@()rng(oldRng));
rng(cfg.seeds.sqnr,'twister');
N=cfg.fixedPoint.sqnrSamples;
bits=repmat([0;0;0;1;1;0;1;1],ceil(N/4),1);
qpsk=qpsk_mod(bits); qpsk=qpsk(1:N);
channel=(randn(N,1)+1i*randn(N,1))/sqrt(2);
W=randn(cfg.Nt,N)+1i*randn(cfg.Nt,N);
W=W./sqrt(sum(abs(W).^2,1));
beamformer=W(:);
H=(randn(cfg.Nr,cfg.Nt,N)+1i*randn(cfg.Nr,cfg.Nt,N))/sqrt(2);
effective=reshape(sum(H.*reshape(W,1,cfg.Nt,N),2),cfg.Nr,N);
classes={'QPSK symbols';'Rayleigh channel coefficients'; ...
    'Normalized beamformer components';'Effective-channel samples'};
signals={qpsk;channel;beamformer;effective(:)};
Fvalues=cfg.fixedPoint.fractionalSweep(:);
rows=numel(Fvalues)*numel(classes);
FractionalBits=zeros(rows,1); Category=cell(rows,1); SignalPower=zeros(rows,1);
ErrorPower=zeros(rows,1); SQNRdB=zeros(rows,1); MaxAbsError=zeros(rows,1);
SaturationCount=zeros(rows,1); row=0;
for f=1:numel(Fvalues)
    format=cfg.fixedPoint; format.fractionalBits=Fvalues(f);
    for c=1:numel(classes)
        [~,st]=quantize_complex(signals{c},format); row=row+1;
        FractionalBits(row)=Fvalues(f); Category{row}=classes{c};
        SignalPower(row)=st.signalPower; ErrorPower(row)=st.quantizationNoisePower;
        SQNRdB(row)=st.sqnrDb; MaxAbsError(row)=st.maxAbsError;
        SaturationCount(row)=st.saturationCount;
    end
end
results=table(FractionalBits,Category,SignalPower,ErrorPower,SQNRdB, ...
    MaxAbsError,SaturationCount);
qpskFormat=cfg.fixedPoint; [qpskQuantized,qpskStats]=quantize_complex(qpsk,qpskFormat);
samples=struct('qpsk',qpsk,'qpskQuantized',qpskQuantized, ...
    'qpskStats',qpskStats,'channel',channel,'beamformer',beamformer, ...
    'effectiveChannel',effective(:),'sampleMagnitude',abs([qpsk;channel;beamformer;effective(:)]), ...
    'sampleErrorMagnitude',abs([qpskQuantized-qpsk; ...
    quantize_complex(channel,qpskFormat)-channel; ...
    quantize_complex(beamformer,qpskFormat)-beamformer; ...
    quantize_complex(effective(:),qpskFormat)-effective(:)]));
fprintf('\nQuantization-only SQNR sweep (no channel/data noise):\n');
disp(results(results.FractionalBits==cfg.fixedPoint.fractionalBits,:));
if ~isempty(outputDir)
    if ~exist(outputDir,'dir'), mkdir(outputDir); end
    writetable(results,fullfile(outputDir,'fixed_point_sqnr.csv'));
    writetable(table(qpsk(1:min(4,N)),qpskQuantized(1:min(4,N)), ...
        'VariableNames',{'FloatingQPSK','QuantizedQPSK'}), ...
        fullfile(outputDir,'fixed_point_constellation.csv'));
    save(fullfile(outputDir,'fixed_point_sqnr.mat'),'results','samples','cfg');
    f=figure('Visible','off','Color','w'); hold on;
    for c=1:numel(classes)
        idx=strcmp(results.Category,classes{c});
        plot(results.FractionalBits(idx),results.SQNRdB(idx),'-o','LineWidth',1.3);
    end
    grid on; xlabel('Fractional bits (16 total bits)'); ylabel('SQNR (dB)');
    title('Quantization-only SQNR versus fractional bits (16-bit signed format)');
    legend(classes,'Location','northwest');
    exportgraphics(f,fullfile(outputDir,'fixed_point_sqnr.png'),'Resolution',180); close(f);
    f=figure('Visible','off','Color','w');
    plot(real(qpsk),imag(qpsk),'bo','MarkerSize',8,'LineWidth',1.2); hold on;
    plot(real(qpskQuantized),imag(qpskQuantized),'rx','MarkerSize',9,'LineWidth',1.5);
    grid on; axis equal; xlabel('In-phase'); ylabel('Quadrature');
    title(sprintf('QPSK constellation, signed Q%d.%d saturating', ...
        cfg.fixedPoint.totalBits-cfg.fixedPoint.fractionalBits, ...
        cfg.fixedPoint.fractionalBits));
    legend('Floating point','Quantized');
    exportgraphics(f,fullfile(outputDir,'fixed_point_constellation.png'),'Resolution',180); close(f);
    f=figure('Visible','off','Color','w');
    scatter(samples.sampleMagnitude,samples.sampleErrorMagnitude,8,'filled');
    grid on; xlabel('Floating-point signal magnitude'); ylabel('Absolute quantization error');
    title('Q4.12 quantization error versus signal magnitude');
    exportgraphics(f,fullfile(outputDir,'fixed_point_error_vs_magnitude.png'),'Resolution',180); close(f);
end
end
