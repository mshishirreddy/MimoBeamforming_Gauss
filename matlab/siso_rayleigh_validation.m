function results = siso_rayleigh_validation(outputDir, cfg)
%SISO_RAYLEIGH_VALIDATION Unit-energy QPSK over iid Rayleigh fading.
% Es=1, Eb=Es/2=1/2. For gamma_b=Eb/N0, complex noise has E|n|^2=N0
% and N0=1/(2*gamma_b), so each real component has variance N0/2.
if nargin < 1, outputDir = ''; end
if nargin < 2 || isempty(cfg), cfg = struct(); end
cfg = mimo_default_config('siso',cfg);
assert(mod(cfg.maxBits,2)==0 && mod(cfg.frameBits,2)==0, ...
    'QPSK bit budgets must be even.');

oldRng = rng;
rngCleanup = onCleanup(@() rng(oldRng));
rng(cfg.seed,'twister');

nSNR = numel(cfg.EbN0_dB);
errors = zeros(nSNR,1);
bits = zeros(nSNR,1);
ber = zeros(nSNR,1);
ciLow = zeros(nSNR,1);
ciHigh = zeros(nSNR,1);
gammaB = 10.^(cfg.EbN0_dB(:)/10);
theory = 0.5*(1-sqrt(gammaB./(1+gammaB)));

for k = 1:nSNR
    N0 = 1/(2*gammaB(k));
    nErr = 0;
    nTest = 0;
    while nTest < cfg.maxBits && nErr < cfg.targetErrors
        thisBits = min(cfg.frameBits,cfg.maxBits-nTest);
        thisBits = thisBits-mod(thisBits,2);
        assert(thisBits > 0,'No even-sized bit frame remains.');
        nSym = thisBits/2;
        txBits = randi([0 1],thisBits,1);
        tx = qpsk_mod(txBits);
        h = (randn(nSym,1)+1i*randn(nSym,1))/sqrt(2);
        noise = sqrt(N0/2)*(randn(nSym,1)+1i*randn(nSym,1));
        y = h.*tx + noise;
        z = conj(h).*y./abs(h).^2;
        rxBits = qpsk_demod(z);
        bitErrors = reshape(rxBits ~= txBits,2,[]);
        symbolErrors = sum(bitErrors,1).';
        remainingErrors = cfg.targetErrors-nErr;
        if sum(symbolErrors) >= remainingErrors
            lastSymbol = find(cumsum(symbolErrors) >= remainingErrors,1,'first');
            nErr = nErr + sum(symbolErrors(1:lastSymbol));
            nTest = nTest + 2*lastSymbol;
        else
            nErr = nErr + sum(symbolErrors);
            nTest = nTest + thisBits;
        end
    end
    errors(k) = nErr;
    bits(k) = nTest;
    ber(k) = nErr/nTest;
    [ciLow(k),ciHigh(k)] = wilson_interval(nErr,nTest,0.95);
    fprintf('SISO Eb/N0=%2d dB | %d/%d errors/bits, BER=%.6g, theory=%.6g\n', ...
        cfg.EbN0_dB(k),nErr,nTest,ber(k),theory(k));
end

results = table(cfg.EbN0_dB(:),errors,bits,ber,ciLow,ciHigh,theory, ...
    'VariableNames',{'EbN0_dB','Errors','Bits','BER','Wilson95Low', ...
    'Wilson95High','TheoryRayleighQPSK'});

if ~isempty(outputDir)
    if ~exist(outputDir,'dir'), mkdir(outputDir); end
    writetable(results,fullfile(outputDir,'siso_rayleigh_ber.csv'));
    save(fullfile(outputDir,'siso_rayleigh_ber.mat'),'results','cfg');
    f = figure('Visible','off','Color','w');
    hold on;
    idx = ber > 0;
    hMeasured = semilogy(cfg.EbN0_dB(idx),ber(idx),'o-', ...
        'LineWidth',1.5,'MarkerSize',6);
    hTheory = semilogy(cfg.EbN0_dB,theory,'k--','LineWidth',1.5);
    hZero = semilogy(cfg.EbN0_dB(~idx),ciHigh(~idx),'v', ...
        'LineStyle','none','MarkerSize',7,'LineWidth',1.3);
    set(gca,'YScale','log');
    grid on; xticks(cfg.EbN0_dB);
    xlabel('E_b/N_0 (dB)'); ylabel('BER');
    title('SISO coherent QPSK over unit-power Rayleigh fading');
    if any(~idx)
        legend([hMeasured hTheory hZero],{'Simulated BER', ...
            'Analytical Rayleigh BER','Zero errors: Wilson 95% upper bound'}, ...
            'Location','southwest');
    else
        legend([hMeasured hTheory],{'Simulated BER','Analytical Rayleigh BER'}, ...
            'Location','southwest');
    end
    visibleValues = [theory(:); ber(ber>0); ciHigh(~idx)];
    ylim([max(1e-9,min(visibleValues)*0.5),max(visibleValues)*2]);
    exportgraphics(f,fullfile(outputDir,'siso_rayleigh_ber.png'),'Resolution',180);
    close(f);
end
end
