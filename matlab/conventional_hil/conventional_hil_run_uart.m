function results = conventional_hil_run_uart(cfg)
%CONVENTIONAL_HIL_RUN_UART Execute explicitly requested physical HIL tests.
% This function opens only the named port supplied by the caller.
if nargin<1||~isstruct(cfg),error('conventional_hil_run_uart:Config','HIL configuration must be a struct.');end
allowed={'Port','BaudRate','TimeoutSeconds','Seed','TestCount'};
if any(~ismember(fieldnames(cfg),allowed))||~isfield(cfg,'Port')||isempty(cfg.Port),error('conventional_hil_run_uart:Config','HIL requires Port; allowed fields: Port, BaudRate, TimeoutSeconds, Seed, TestCount.');end
if isstring(cfg.Port)&&isscalar(cfg.Port),cfg.Port=char(cfg.Port);end
if ~ischar(cfg.Port)||isempty(strtrim(cfg.Port)),error('conventional_hil_run_uart:Port','Port must be an explicit nonempty port name.');end
baud=fieldOr(cfg,'BaudRate',115200); timeout=fieldOr(cfg,'TimeoutSeconds',5); seed=fieldOr(cfg,'Seed',20261029); testCount=fieldOr(cfg,'TestCount',1);
if ~isscalar(baud)||~isfinite(baud)||baud<1||baud~=floor(baud),error('conventional_hil_run_uart:Baud','BaudRate must be a positive integer.');end
if ~isscalar(timeout)||~isfinite(timeout)||timeout<=0,error('conventional_hil_run_uart:Timeout','TimeoutSeconds must be positive and finite.');end
if ~isscalar(seed)||~isfinite(seed)||seed<0||seed~=floor(seed)||seed>2^32-1,error('conventional_hil_run_uart:Seed','Seed must be uint32.');end
if ~isscalar(testCount)||~isfinite(testCount)||testCount<1||testCount>3||testCount~=floor(testCount),error('conventional_hil_run_uart:TestCount','TestCount must be 1, 2, or 3.');end
root=fileparts(mfilename('fullpath')); runDir=createRunDirectory(root); cases=makeHILCases(seed); rows=repmat(emptyRow(),0,1); port=[]; cleanup=[];
try
    port=serialport(cfg.Port,baud); cleanup=onCleanup(@()closePort(port)); %#ok<NASGU>
    port.Timeout=timeout; port.DataBits=8; port.Parity='none'; port.StopBits=1; port.FlowControl='none';
    transport=struct('writeSome',@(bytes)writeSome(port,bytes),'readSome',@(limit)readSome(port,limit));
    for k=1:testCount
        t=tic; c=cases(k); expected=conventional_hil_protocol('reference',c.A,c.B);
        row=emptyRow(); row.TestId=c.id; row.Category='physical HIL'; row.Seed=c.seed;
        row.InputJSON=jsonencode(matrixJson(c.A,c.B)); row.ExpectedJSON=jsonencode(resultJson(expected));
        try
            exchange=conventional_hil_exchange(transport,uint16(k),c.A,c.B,timeout);
            response=exchange.response; row.ActualJSON=jsonencode(resultJson(response.result)); row.UARTRoundTripSeconds=exchange.wireRoundTripSeconds;
            if response.status~=0,error('conventional_hil_run_uart:DeviceStatus','Device returned status %u.',response.status);end
            row.MaxAbsError=maxResultError(expected,response.result);
            if row.MaxAbsError~=0,error('conventional_hil_run_uart:Mismatch','Raw fixed-point results differ (max absolute raw error %.0f).',row.MaxAbsError);end
            row.Status='PASS'; row.ErrorDetails='Exact signed 40-bit raw result match.';
        catch ME
            row.Status='FAIL'; row.ErrorDetails=sprintf('%s: %s',ME.identifier,ME.message);
        end
        row.ExecutionSeconds=toc(t); rows(end+1,1)=row; %#ok<AGROW>
        if ~strcmp(row.Status,'PASS'),break;end
    end
catch ME
    row=emptyRow(); row.TestId='uart_open_or_setup'; row.Category='physical HIL'; row.Status='FAIL';
    row.ErrorDetails=sprintf('%s: %s',ME.identifier,ME.message); rows(end+1,1)=row;
end
if ~isempty(cleanup),clear cleanup;end
passCount=sum(strcmp({rows.Status},'PASS')); failCount=sum(strcmp({rows.Status},'FAIL'));
status='PASS'; if failCount>0||passCount~=testCount,status='FAIL';end
configuration=struct('mode','hil','port',cfg.Port,'baudRate',baud,'dataBits',8,'parity','none','stopBits',1, ...
    'flowControl','none','timeoutSeconds',timeout,'seed',seed,'requestedTestCount',testCount, ...
    'hardwareOperation','UART transaction only; no programming');
hashes=collectHILHashes(root);
results=struct('mode','hil','status',status,'physicalHardwareValidated',passCount>0,'physicalSerialAccessed',true, ...
    'passCount',passCount,'failCount',failCount,'runDirectory',runDir,'testResults',rows, ...
    'sourceHashes',hashes,'fpgaComputeLatencyAvailable',false);
conventional_hil_write_uart_artifacts(runDir,results,configuration,hashes);
fprintf('HIL run: %s (%d pass, %d fail). No programming was performed.\n',status,passCount,failCount);
fprintf('Artifacts: %s\n',runDir);
end

function cases=makeHILCases(seed)
z=int16(zeros(4)); I=int16(eye(4)*4096);
B=struct('real',int16([4096 -2048 1024 256;-512 2048 -3072 1024;1536 -1024 4096 -256;768 512 -2048 3072]), ...
    'imag',int16([-1024 512 2048 -4096;256 -1536 512 1024;-2048 3072 -512 768;4096 -256 1024 -1536]));
cases(1)=struct('id','identity_times_signed_complex','seed',NaN,'A',struct('real',I,'imag',z),'B',B);
cases(2)=struct('id','zero_matrices','seed',NaN,'A',struct('real',z,'imag',z),'B',struct('real',z,'imag',z));
s=RandStream('mt19937ar','Seed',double(seed)); ar=int16(randi(s,[-32768 32767],4,4)); ai=int16(randi(s,[-32768 32767],4,4));
br=int16(randi(s,[-32768 32767],4,4)); bi=int16(randi(s,[-32768 32767],4,4));
cases(3)=struct('id','seeded_random_complex','seed',double(seed),'A',struct('real',ar,'imag',ai),'B',struct('real',br,'imag',bi));
end

function n=writeSome(port,bytes)
write(port,uint8(bytes),'uint8'); n=numel(bytes);
end
function bytes=readSome(port,limit)
available=port.NumBytesAvailable; n=min(double(available),double(limit));
if n<=0,bytes=zeros(1,0,'uint8');else,bytes=reshape(read(port,n,'uint8'),1,[]);end
end
function closePort(port)
try,delete(port);catch,end
end
function value=fieldOr(s,name,default)
if isfield(s,name),value=double(s.(name));else,value=default;end
end
function row=emptyRow()
row=struct('TestId','','Category','','Seed',NaN,'Status','','InputJSON','', ...
    'ExpectedJSON','','ActualJSON','','MaxAbsError',NaN,'ExecutionSeconds',NaN, ...
    'UARTRoundTripSeconds',NaN,'FPGAComputeSeconds',NaN,'ErrorDetails','','ExecutionMode','hil');
end
function j=matrixJson(A,B)
j=struct('A_real_raw',double(A.real),'A_imag_raw',double(A.imag),'B_real_raw',double(B.real),'B_imag_raw',double(B.imag));
end
function j=resultJson(x)
j=struct('real_accumulator_raw',double(x.real),'imag_accumulator_raw',double(x.imag));
end
function e=maxResultError(a,b)
e=max([max(abs(double(a.real(:))-double(b.real(:)))),max(abs(double(a.imag(:))-double(b.imag(:))))]);
end
function runDir=createRunDirectory(root)
parent=fullfile(root,'results','runs'); if ~exist(parent,'dir'),mkdir(parent);end
stamp=char(datetime('now','Format','yyyyMMdd_HHmmss_SSS')); runDir=fullfile(parent,['hil_' stamp]); suffix=0;
while exist(runDir,'dir'),suffix=suffix+1;runDir=fullfile(parent,sprintf('hil_%s_%02d',stamp,suffix));end
[ok,msg]=mkdir(runDir);if ~ok,error('conventional_hil_run_uart:RunDir','%s',msg);end
end
function hashes=collectHILHashes(root)
rel={'conventional_hil_test.m','conventional_hil_offline_tests.m','conventional_hil_protocol.m','conventional_hil_exchange.m','conventional_hil_run_uart.m', ...
    'firmware/conventional_uart_server/docs/PROTOCOL.md','firmware/conventional_uart_server/docs/BUILD.md', ...
    'tools/build_conventional_uart_server.ps1','tools/export_current_conventional_xsa.tcl', ...
    'reports/export_current_conventional_xsa_20261029.log','reports/build_conventional_uart_server_20261029.log', ...
    'reports/conventional_xsa_interface_audit_20261029.txt', ...
    'reports/conventional_uart_protocol_hashes_20261029.sha256', ...
    'conventional_hil_results_table.m','conventional_hil_write_uart_artifacts.m', ...
    'firmware/vitis_workspace/conventional_uart_server/src/main.c','firmware/vitis_workspace/conventional_uart_server/src/conventional_protocol.c', ...
    'firmware/vitis_workspace/conventional_uart_server/src/conventional_protocol.h','hardware/conventional_timing_fixed_20261029.xsa', ...
    'bitstream/conventional_timing_fixed_20261029.bit','firmware/vitis_workspace/conventional_uart_server/Debug/conventional_uart_server.elf'};
hashes=struct('Path',{},'SHA256',{});
for k=1:numel(rel),f=fullfile(root,rel{k});if exist(f,'file')==2,hashes(end+1)=struct('Path',rel{k},'SHA256',sha256File(f));end,end
end
function hash=sha256File(path)
fid=fopen(path,'rb');if fid<0,error('conventional_hil_run_uart:Hash','Cannot read %s',path);end
c=onCleanup(@()fclose(fid)); bytes=fread(fid,Inf,'*uint8'); md=java.security.MessageDigest.getInstance('SHA-256');
md.update(typecast(bytes(:),'int8'));digest=typecast(md.digest(),'uint8');hash=lower(reshape(dec2hex(digest,2)',1,[]));clear c;
end
