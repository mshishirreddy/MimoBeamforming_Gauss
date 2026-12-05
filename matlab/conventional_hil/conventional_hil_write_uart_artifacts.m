function conventional_hil_write_uart_artifacts(runDir,results,configuration,hashes)
%CONVENTIONAL_HIL_WRITE_UART_ARTIFACTS Write HIL diagnostics and CSV export.
% Save raw results and the detailed summary before the CSV projection so a
% CSV serialization failure cannot erase evidence from a completed attempt.

save(fullfile(runDir,'hil_results.mat'),'results','configuration','hashes','-v7');

fid=fopen(fullfile(runDir,'source_hashes.sha256'),'wt');
if fid<0,error('conventional_hil_write_uart_artifacts:HashManifest','Cannot write hashes.');end
c=onCleanup(@()fclose(fid));
for k=1:numel(hashes)
    fprintf(fid,'%s  %s\n',hashes(k).SHA256,hashes(k).Path);
end
clear c;

writeHILSummary(fullfile(runDir,'SUMMARY.md'),results,configuration);
writetable(conventional_hil_results_table(results.testResults), ...
    fullfile(runDir,'test_results.csv'));
end

function writeHILSummary(path,results,configuration)
fid=fopen(path,'wt');
if fid<0,error('conventional_hil_write_uart_artifacts:Summary','Cannot write summary.');end
c=onCleanup(@()fclose(fid));
fprintf(fid,['# Conventional UART HIL run\n\n- Status: %s\n- Pass: %d\n- Fail: %d\n' ...
    '- Port: %s\n- Baud/framing: %d baud, 8-N-1, no flow control\n' ...
    '- FPGA compute-only latency: unavailable; wire transaction time is logged separately\n' ...
    '- FPGA programmed by harness: no\n'], ...
    results.status,results.passCount,results.failCount,configuration.port,configuration.baudRate);
fprintf(fid,['\nThe MAT file contains the complete unmodified result structures. ' ...
    'The CSV is a fixed-schema, one-row-per-test projection.\n']);
fprintf(fid,'\n## Configuration\n\n```json\n%s\n```\n', ...
    jsonencode(jsonCompatibleForSummary(configuration)));
for k=1:numel(results.testResults)
    fprintf(fid,'\n## Test %d\n\n```json\n%s\n```\n', ...
        k,jsonencode(jsonCompatibleForSummary(results.testResults(k))));
end
clear c;
end

function output=jsonCompatibleForSummary(input)
if isnumeric(input) && ~isreal(input)
    output=struct('real',jsonCompatibleForSummary(real(input)), ...
        'imag',jsonCompatibleForSummary(imag(input)));
elseif isstruct(input)
    output=input;names=fieldnames(input);
    for row=1:numel(input)
        for k=1:numel(names)
            output(row).(names{k})=jsonCompatibleForSummary(input(row).(names{k}));
        end
    end
elseif iscell(input)
    output=cell(size(input));
    for k=1:numel(input),output{k}=jsonCompatibleForSummary(input{k});end
else
    output=input;
end
end
