function [rows,cases,blockedItems] = conventional_hil_offline_tests(root,seed,runDir)
% Offline-only component tests. No serial or hardware APIs are used here.
cases = makeCases(seed);
rows = repmat(emptyRow(),0,1);
for k = 1:numel(cases)
    item = cases(k);
    rows(end+1,1) = runCase(['reference_' item.id],'fixed-point reference', ...
        item.seed,@() testReference(item)); %#ok<AGROW>
end
rows(end+1,1)=runCase('q412_conversion_signed_edges','fixed-point conversion',NaN,@testQ412); %#ok<AGROW>
rows(end+1,1)=runCase('input_matrix_pack_roundtrip','AXI register packing',NaN,@() testInputPacking(cases(11))); %#ok<AGROW>
rows(end+1,1)=runCase('result_signed40_roundtrip','AXI register packing',NaN,@testResultPacking); %#ok<AGROW>
rows(end+1,1)=runCase('cfp_crc16_ccitt_false_vector','CFP1 protocol',NaN,@testProtocolCrc); %#ok<AGROW>
rows(end+1,1)=runCase('cfp_request_frame_roundtrip','CFP1 protocol',NaN,@() testProtocolRequest(cases(8))); %#ok<AGROW>
rows(end+1,1)=runCase('cfp_response_frame_roundtrip','CFP1 protocol',NaN,@() testProtocolResponse(cases(8))); %#ok<AGROW>
rows(end+1,1)=runCase('cfp_malformed_response_validation','CFP1 parser errors',NaN,@() testProtocolMalformed(cases(8))); %#ok<AGROW>
rows(end+1,1)=runCase('cfp_reference_crosscheck','independent reference',NaN,@() testProtocolReference(cases)); %#ok<AGROW>
rows(end+1,1)=runCase('known_identity_and_negative_shift','reference sanity',NaN,@testKnownVectors); %#ok<AGROW>
rows(end+1,1)=runCase('four_term_accumulator_range','fixed-point range',NaN,@() testAccumulatorRange(cases(11))); %#ok<AGROW>
rows(end+1,1)=runCase('mock_axi_register_end_to_end','mock AXI transport',NaN,@() testMockAxi(cases(8))); %#ok<AGROW>
rows(end+1,1)=runCase('mock_uart_partial_read_write_exchange','mock byte transport',NaN,@() testMockByteExchange(cases(8))); %#ok<AGROW>
rows(end+1,1)=runCase('mock_uart_double_partial_read_exchange','mock byte transport',NaN, ...
    @() testMockDoubleReadExchange(cases(8))); %#ok<AGROW>
rows(end+1,1)=runCase('mock_uart_invalid_read_values_rejected','mock byte transport',NaN, ...
    @() testInvalidMockReadValues(cases(8))); %#ok<AGROW>
rows(end+1,1)=runCase('mock_uart_bounded_response_timeout','mock byte transport',NaN,@() testMockByteTimeout(cases(8))); %#ok<AGROW>
rows(end+1,1)=runCase('mock_transport_bounded_timeout','mock error path',NaN,@testTimeout); %#ok<AGROW>
rows(end+1,1)=runCase('malformed_register_status_and_result','register response checks',NaN,@testMalformed); %#ok<AGROW>
rows(end+1,1)=runCase('cleanup_after_injected_exception','cleanup error path',NaN,@testCleanup); %#ok<AGROW>
rows(end+1,1)=runCase('offline_path_has_no_serial_api_calls','offline safety',NaN,@() testNoSerialApis(root)); %#ok<AGROW>
rows(end+1,1)=runCase('hil_requires_explicit_port','HIL safety guard',NaN,@testHilExplicitPort); %#ok<AGROW>
rows(end+1,1)=runCase('result_artifact_write_readback','result reporting',NaN,@() testReporting(runDir)); %#ok<AGROW>
rows(end+1,1)=runCase('heterogeneous_result_csv_serialization','result reporting',NaN, ...
    @() testHeterogeneousResultCsv(runDir)); %#ok<AGROW>

blockedItems = { ...
    'Physical UART exchange on the user-reported COM8 connection', ...
    'Execution of the firmware against the programmed FPGA and hardware result comparison'};
why = ['Not run by design: the user instructed that COM8 and board operations remain untouched. ' ...
    'Offline protocol tests and the ARM firmware build do not establish physical hardware behavior.'];
for k = 1:numel(blockedItems)
    r=emptyRow();
    r.TestId=['blocked_' regexprep(lower(blockedItems{k}),'[^a-z0-9]+','_')];
    r.Category='physical HIL'; r.Status='BLOCKED'; r.ErrorDetails=why;
    rows(end+1,1)=r; %#ok<AGROW>
end
end

function cases=makeCases(seed)
z=int16(zeros(4,4)); I=int16(eye(4)*4096);
proto=struct('id','','seed',NaN,'A',mat(z,z),'B',mat(z,z));
cases=repmat(proto,1,12);
cases(1)=item('zero',NaN,mat(z,z),mat(z,z));
cases(2)=item('identity',NaN,mat(I,z),mat(int16([4096 0 0 0;0 -2048 0 0;0 0 8192 0;0 0 0 12288]), ...
    int16([0 512 0 0;-256 0 0 0;0 0 -1024 0;0 0 0 2048])));
cases(3)=item('diagonal',NaN, ...
    mat(int16(diag([4096 -2048 8192 12288])),int16(diag([512 1024 -256 -4096]))), ...
    mat(int16(diag([2048 4096 -8192 1024])),int16(diag([-1024 256 512 2048]))));
ar=z; ai=z; br=z; bi=z; ar(1,1)=4096; ai(1,1)=-1024; ar(3,4)=-2048; bi(3,4)=512;
br(1,1)=2048; bi(1,1)=1024; br(3,4)=4096; bi(3,4)=-2048;
cases(4)=item('sparse',NaN,mat(ar,ai),mat(br,bi));
cases(5)=item('positive_real',NaN,mat(int16(1024*ones(4)),z),mat(int16(2048*ones(4)),z));
cases(6)=item('negative_real',NaN,mat(int16(-1536*ones(4)),z),mat(int16(-512*ones(4)),z));
cases(7)=item('pure_imaginary',NaN,mat(z,int16([1024 -2048 512 4096;-512 1536 -1024 2048;3072 -256 768 -4096;128 256 -512 1024])), ...
    mat(z,int16([-2048 512 4096 -1024;1024 -512 2048 -256;-4096 3072 256 768;512 -1024 1536 -2048])));
cases(8)=item('general_complex',NaN, ...
    mat(int16([4096 -2048 1024 256;-512 2048 -3072 1024;1536 -1024 4096 -256;768 512 -2048 3072]), ...
        int16([-1024 512 2048 -4096;256 -1536 512 1024;-2048 3072 -512 768;4096 -256 1024 -1536])), ...
    mat(int16([2048 512 -1024 3072;-4096 1024 256 -512;768 -2048 1536 4096;-256 512 -3072 1024]), ...
        int16([512 -1024 2048 256;3072 -512 -1536 1024;-256 4096 512 -2048;1024 -3072 768 -512])));
s=RandStream('mt19937ar','Seed',double(seed));
a=mat(int16(randi(s,[-32768 32767],4,4)),int16(randi(s,[-32768 32767],4,4)));
b=mat(int16(randi(s,[-32768 32767],4,4)),int16(randi(s,[-32768 32767],4,4)));
cases(9)=item('seeded_random_a',double(seed),a,b);
s=RandStream('mt19937ar','Seed',mod(double(seed)+1,2^32));
a=mat(int16(randi(s,[-32768 32767],4,4)),int16(randi(s,[-32768 32767],4,4)));
b=mat(int16(randi(s,[-32768 32767],4,4)),int16(randi(s,[-32768 32767],4,4)));
cases(10)=item('seeded_random_b',mod(double(seed)+1,2^32),a,b);
ea=int16([intmin('int16') intmax('int16') intmin('int16') intmax('int16');intmax('int16') intmin('int16') intmax('int16') intmin('int16'); ...
    intmin('int16') intmin('int16') intmax('int16') intmax('int16');intmax('int16') intmax('int16') intmin('int16') intmin('int16')]);
cases(11)=item('signed_q412_boundaries',NaN,mat(ea,fliplr(ea)),mat(rot90(ea),rot90(fliplr(ea))));
ar=z; ai=z; br=z; bi=z; ar(1,1)=1; ai(1,1)=1; br(1,1)=-1;
cases(12)=item('negative_arithmetic_shift',NaN,mat(ar,ai),mat(br,bi));
end

function x=item(id,seed,A,B), x=struct('id',id,'seed',seed,'A',A,'B',B); end
function x=mat(r,i), x=struct('real',r,'imag',i); end
function r=emptyRow()
r=struct('TestId','','Category','','Seed',NaN,'Status','','InputJSON','', ...
    'ExpectedJSON','','ActualJSON','','MaxAbsError',NaN,'ExecutionSeconds',NaN, ...
    'ErrorDetails','','ExecutionMode','offline');
end
function r=runCase(id,category,seed,fn)
r=emptyRow(); r.TestId=id; r.Category=category; r.Seed=seed; t=tic;
try
    p=fn(); r.Status='PASS';
    if isfield(p,'input'), r.InputJSON=jsonencode(p.input); end
    if isfield(p,'expected'), r.ExpectedJSON=jsonencode(p.expected); end
    if isfield(p,'actual'), r.ActualJSON=jsonencode(p.actual); end
    if isfield(p,'maxError'), r.MaxAbsError=p.maxError; end
    if isfield(p,'details'), r.ErrorDetails=p.details; end
catch ME
    r.Status='FAIL'; r.ErrorDetails=sprintf('%s: %s',ME.identifier,ME.message);
end
r.ExecutionSeconds=toc(t);
end

function p=testReference(x)
a=refInt64(x.A,x.B); b=refDouble(x.A,x.B); e=diffOut(a,b);
assert(e==0,'Independent integer and double reference models differ.');
p=struct('input',matJson(x.A,x.B),'expected',outJson(a),'actual',outJson(b), ...
    'maxError',e,'details','Exact integer comparison; no numerical tolerance.');
end
function out=refInt64(A,B)
out=struct('real',int64(zeros(4)),'imag',int64(zeros(4)));
for r=1:4, for c=1:4
    sr=int64(0); si=int64(0);
    for k=1:4
        ar=int64(A.real(r,k)); ai=int64(A.imag(r,k));
        br=int64(B.real(k,c)); bi=int64(B.imag(k,c));
        sr=wrap40(sr+idivide(ar*br-ai*bi,int64(4096),'floor'));
        si=wrap40(si+idivide(ar*bi+ai*br,int64(4096),'floor'));
    end
    out.real(r,c)=sr; out.imag(r,c)=si;
end, end
end
function out=refDouble(A,B)
% Every product and sum is an exact integer smaller than 2^53.
out=struct('real',int64(zeros(4)),'imag',int64(zeros(4)));
for r=1:4, for c=1:4
    sr=0; si=0;
    for k=1:4
        ar=double(A.real(r,k)); ai=double(A.imag(r,k));
        br=double(B.real(k,c)); bi=double(B.imag(k,c));
        sr=mod(sr+floor((ar*br-ai*bi)/4096),2^40);
        si=mod(si+floor((ar*bi+ai*br)/4096),2^40);
    end
    if sr>=2^39, sr=sr-2^40; end
    if si>=2^39, si=si-2^40; end
    out.real(r,c)=int64(sr); out.imag(r,c)=int64(si);
end, end
end
function x=wrap40(x)
x=mod(x,int64(1099511627776));
if x>=int64(549755813888), x=x-int64(1099511627776); end
end
function e=diffOut(a,b)
e=max([max(abs(double(a.real(:))-double(b.real(:)))),max(abs(double(a.imag(:))-double(b.imag(:))))]);
end
function j=matJson(A,B)
j=struct('A_real_raw',double(A.real),'A_imag_raw',double(A.imag), ...
    'B_real_raw',double(B.real),'B_imag_raw',double(B.imag));
end
function j=outJson(x)
j=struct('real_accumulator_raw',double(x.real),'imag_accumulator_raw',double(x.imag));
end

function p=testQ412()
v=[-8 -1 -0.25 -1/4096 0 1/4096 0.25 1 32767/4096];
want=int16([-32768 -4096 -1024 -1 0 1 1024 4096 32767]); got=zeros(1,numel(v),'int16');
for k=1:numel(v), got(k)=encodeQ(v(k)); end
assert(isequal(got,want),'Signed Q4.12 encode mismatch.');
for k=1:numel(v), assert(decodeQ(got(k))==double(want(k))/4096); end
assert(expectError(@()encodeQ(8),'conventional_hil_offline_tests:InputRange'));
assert(expectError(@()encodeQ(NaN),'conventional_hil_offline_tests:InputNonfinite'));
p=struct('input',v,'expected',double(want),'actual',double(got),'maxError',0, ...
    'details','Signed endpoints, negative values, one LSB, and range rejection passed.');
end
function q=encodeQ(x)
if ~isscalar(x)||~isfinite(x), error('conventional_hil_offline_tests:InputNonfinite','Expected finite scalar.'); end
n=round(double(x)*4096);
if n< -32768||n>32767, error('conventional_hil_offline_tests:InputRange','Outside signed Q4.12.'); end
q=int16(n);
end
function x=decodeQ(q), if ~isa(q,'int16'), error('bad'); end, x=double(q)/4096; end

function p=testInputPacking(x)
w=packInputs(x.A,x.B); [a,b]=unpackInputs(w);
assert(isequal(a.real,x.A.real)&&isequal(a.imag,x.A.imag)&&isequal(b.real,x.B.real)&&isequal(b.imag,x.B.imag));
assert(w(1)==packWord(x.A.real(1,1),x.A.imag(1,1)));
assert(w(16)==packWord(x.A.real(4,4),x.A.imag(4,4)));
assert(w(17)==packWord(x.B.real(1,1),x.B.imag(1,1)));
assert(packWord(int16(-4096),int16(-32768))==uint32(hex2dec('8000F000')));
p=struct('input',matJson(x.A,x.B),'expected',double(w),'actual',double(packInputs(a,b)), ...
    'maxError',0,'details','Input words are row-major A then row-major B; real low half, imag high half.');
end
function w=packInputs(A,B)
w=zeros(1,32,'uint32'); ms={A,B};
for m=1:2, for r=1:4, for c=1:4
    w((m-1)*16+(r-1)*4+c)=packWord(ms{m}.real(r,c),ms{m}.imag(r,c));
end,end,end
end
function [A,B]=unpackInputs(w)
if ~isa(w,'uint32')||numel(w)~=32,error('conventional_hil_offline_tests:InputLength','Expected 32 words.');end
rr=int16(zeros(4)); ii=rr; br=rr; bi=rr;
for m=1:2, for r=1:4, for c=1:4
    k=(m-1)*16+(r-1)*4+c; [x,y]=unpackWord(w(k));
    if m==1,rr(r,c)=x;ii(r,c)=y;else,br(r,c)=x;bi(r,c)=y;end
end,end,end
A=mat(rr,ii); B=mat(br,bi);
end
function w=packWord(r,i)
rb=typecast(r,'uint16'); ib=typecast(i,'uint16'); w=bitor(uint32(rb),bitshift(uint32(ib),16));
end
function [r,i]=unpackWord(w)
r=typecast(uint16(bitand(w,uint32(65535))),'int16'); i=typecast(uint16(bitshift(w,-16)),'int16');
end

function p=testResultPacking()
r=int64(zeros(4)); i=r; v=int64([-549755813888 -1 0 1 549755813887]);
% Place boundary values in the first row-major result positions. MATLAB's
% linear indexing is column-major, while the AXI result map is row-major.
r(1,1:4)=v(1:4); r(2,1)=v(5);
i(1,1:4)=v(5:-1:2); i(2,1)=v(1);
x=struct('real',r,'imag',i); w=packResults(x); y=unpackResults(w);
assert(isequal(x.real,y.real)&&isequal(x.imag,y.imag),'40-bit roundtrip mismatch.');
assert(w(1)==0&&w(2)==uint32(hex2dec('FFFFFF80')),'Minimum signed 40-bit encoding mismatch.');
assert(w(5)==uint32(hex2dec('FFFFFFFF'))&&w(6)==uint32(hex2dec('FFFFFFFF')), ...
    'Negative one sign extension mismatch.');
assert(expectError(@()unpackResults(zeros(1,63,'uint32')),'conventional_hil_offline_tests:ResultLength'));
bad=w;bad(2)=uint32(128);
assert(expectError(@()unpackResults(bad),'conventional_hil_offline_tests:SignExtension'));
p=struct('input',double(v),'expected',double(v),'actual',double(v),'maxError',0, ...
    'details','40-bit signed endpoints, ordering, sign extension, and malformed length checked.');
end

function p=testProtocolCrc()
bytes=uint8('123456789'); got=conventional_hil_protocol('crc16',bytes);
assert(got==uint16(hex2dec('29B1')),'CRC-16/CCITT-FALSE check vector mismatch.');
p=struct('input','123456789','expected',hex2dec('29B1'),'actual',double(got), ...
    'maxError',0,'details','CRC-16/CCITT-FALSE: init FFFF, poly 1021, no reflection, xorout 0000.');
end

function p=testProtocolRequest(x)
sequence=uint16(4660); frame=conventional_hil_protocol('encodeRequest',sequence,x.A,x.B);
[A,B,decodedSequence]=conventional_hil_protocol('decodeRequest',frame);
assert(numel(frame)==142,'Request frame must contain 142 bytes.');
assert(isequal(A.real,x.A.real)&&isequal(A.imag,x.A.imag)&& ...
    isequal(B.real,x.B.real)&&isequal(B.imag,x.B.imag)&&decodedSequence==sequence);
p=struct('input',matJson(x.A,x.B),'expected',struct('sequence',double(sequence),'frameBytes',142), ...
    'actual',struct('sequence',double(decodedSequence),'frameBytes',numel(frame)), ...
    'maxError',0,'details','32 complex samples encoded row-major, raw signed int16 little-endian; request CRC validated.');
end

function p=testProtocolResponse(x)
expected=refInt64(x.A,x.B); words=conventional_hil_protocol('resultstowords',expected);
frame=conventional_hil_protocol('encoderesponse',uint16(4660),uint8(0),words);
r=conventional_hil_protocol('parseresponse',frame,uint16(4660));
assert(numel(frame)==270&&r.status==0&&r.payloadLength==256);
assert(isequal(r.words,words)&&isequal(r.result.real,expected.real)&&isequal(r.result.imag,expected.imag));
errFrame=conventional_hil_protocol('encoderesponse',uint16(4661),uint8(6),uint32([]));
err=conventional_hil_protocol('parseresponse',errFrame,uint16(4661));
assert(numel(errFrame)==14&&err.status==6&&isempty(err.words));
p=struct('input',struct('statusSuccessBytes',270,'statusErrorBytes',14), ...
    'expected',outJson(expected),'actual',outJson(r.result),'maxError',0, ...
    'details','Success and empty-payload accelerator-timeout response layouts roundtrip exactly.');
end

function p=testProtocolMalformed(x)
expected=refInt64(x.A,x.B); words=conventional_hil_protocol('resultstowords',expected);
frame=conventional_hil_protocol('encoderesponse',uint16(9),uint8(0),words);
bad=frame;bad(end)=bitxor(bad(end),uint8(1));
assert(expectError(@()conventional_hil_protocol('parseresponse',bad,uint16(9)), ...
    'conventional_hil_protocol:CRC'));
assert(expectError(@()conventional_hil_protocol('parseresponse',frame,uint16(10)), ...
    'conventional_hil_protocol:SequenceMismatch'));
assert(expectError(@()conventional_hil_protocol('parseresponse',frame(1:end-1),uint16(9)), ...
    'conventional_hil_protocol:FrameLength'));
p=struct('input','corrupt CRC, mismatched sequence, truncated frame', ...
    'expected','all malformed frames rejected','actual','all malformed frames rejected', ...
    'maxError',0,'details','Parser rejects invalid checksum, sequence and declared/actual frame length.');
end

function p=testProtocolReference(cases)
maxError=0;
for k=1:numel(cases)
    got=conventional_hil_protocol('reference',cases(k).A,cases(k).B);
    want=refInt64(cases(k).A,cases(k).B);
    maxError=max(maxError,diffOut(got,want));
end
assert(maxError==0,'Protocol reference differs from independent offline integer reference.');
p=struct('input',numel(cases),'expected','all raw outputs identical', ...
    'actual','all raw outputs identical','maxError',maxError, ...
    'details','Protocol fixed-point model crosschecked against separately implemented signed-int64 model.');
end

function p=testMockByteExchange(x)
expected=refInt64(x.A,x.B); words=conventional_hil_protocol('resultstowords',expected);
rx=conventional_hil_protocol('encoderesponse',uint16(77),uint8(0),words);
written=zeros(1,0,'uint8'); cursor=1;
transport=struct('writeSome',@writeSome,'readSome',@readSome);
exchange=conventional_hil_exchange(transport,uint16(77),x.A,x.B,5.0);
want=conventional_hil_protocol('encodeRequest',uint16(77),x.A,x.B);
assert(isequal(written,want),'Exchange did not send the expected request frame.');
assert(isequal(exchange.response.result.real,expected.real)&&isequal(exchange.response.result.imag,expected.imag));
p=struct('input',struct('requestBytes',numel(want),'responseBytes',numel(rx)), ...
    'expected',outJson(expected),'actual',outJson(exchange.response.result),'maxError',0, ...
    'details','Injected transport forced short writes and short reads; no serial API was called.');
    function count=writeSome(bytes)
        count=min(numel(bytes),11); written=[written reshape(bytes(1:count),1,[])]; %#ok<AGROW>
    end
    function bytes=readSome(limit)
        count=min([double(limit),7,numel(rx)-cursor+1]);
        if count<=0,bytes=zeros(1,0,'uint8');else,bytes=rx(cursor:cursor+count-1);cursor=cursor+count;end
    end
end

function p=testMockDoubleReadExchange(x)
expected=refInt64(x.A,x.B); words=conventional_hil_protocol('resultstowords',expected);
rx=conventional_hil_protocol('encoderesponse',uint16(78),uint8(0),words);
cursor=1; chunks=0;
transport=struct('writeSome',@writeAllRequest,'readSome',@readSomeDouble);
exchange=conventional_hil_exchange(transport,uint16(78),x.A,x.B,5.0);
assert(isa(exchange.responseBytes,'uint8')&&isequal(exchange.responseBytes,rx), ...
    'Double read chunks were not normalized and accumulated as response bytes.');
assert(isequal(exchange.response.result.real,expected.real)&& ...
    isequal(exchange.response.result.imag,expected.imag));
assert(chunks>2,'The mock must force multiple partial response reads.');
p=struct('input',struct('responseBytes',numel(rx),'readChunkType','double','maxChunkBytes',7), ...
    'expected',outJson(expected),'actual',outJson(exchange.response.result),'maxError',0, ...
    'details','R2023a-style double chunks were validated, converted to uint8, and accumulated across partial reads.');
    function count=writeAllRequest(bytes),count=numel(bytes);end
    function bytes=readSomeDouble(limit)
        count=min([double(limit),7,numel(rx)-cursor+1]);
        if count<=0
            bytes=zeros(1,0);
        else
            bytes=double(rx(cursor:cursor+count-1));cursor=cursor+count;chunks=chunks+1;
        end
    end
end

function p=testInvalidMockReadValues(x)
invalid={-1,256,1.5,NaN,Inf,complex(1,1)};
for k=1:numel(invalid)
    bad=invalid{k};
    transport=struct('writeSome',@writeAllRequest,'readSome',@readInvalid);
    rejected=false;
    try
        conventional_hil_exchange(transport,uint16(79),x.A,x.B,5.0);
    catch ME
        assert(strcmp(ME.identifier,'conventional_hil_exchange:ReadData'), ...
            'Invalid read value raised the wrong error identifier.');
        assert(contains(ME.message,'real, finite integers in [0,255]'), ...
            'Invalid read value error is not actionable.');
        rejected=true;
    end
    assert(rejected,'Transport accepted an invalid byte value.');
end
p=struct('input','negative, oversized, fractional, NaN, Inf, and complex numeric values', ...
    'actual','negative, oversized, fractional, nonfinite and complex values rejected', ...
    'maxError',0,'details','Invalid transport values fail before response parsing with an actionable byte-range message.');
    function count=writeAllRequest(bytes),count=numel(bytes);end
    function bytes=readInvalid(~),bytes=bad;end
end

function p=testMockByteTimeout(x)
transport=struct('writeSome',@writeSome,'readSome',@readNone);
assert(expectError(@()conventional_hil_exchange(transport,uint16(1),x.A,x.B,0.01), ...
    'conventional_hil_exchange:ReadTimeout'));
p=struct('input','empty injected response stream','expected','bounded timeout', ...
    'actual','bounded timeout','maxError',0,'details','Response wait ended at the supplied finite timeout.');
    function count=writeSome(bytes),count=numel(bytes);end
    function bytes=readNone(~),bytes=zeros(1,0,'uint8');end
end
function w=packResults(x)
w=zeros(1,64,'uint32');
for r=1:4,for c=1:4
    pe=(r-1)*4+c-1; b=4*pe+1;
    [w(b),w(b+1)]=encode40(x.real(r,c)); [w(b+2),w(b+3)]=encode40(x.imag(r,c));
end,end
end
function x=unpackResults(w)
if ~isa(w,'uint32')||numel(w)~=64,error('conventional_hil_offline_tests:ResultLength','Expected 64 words.');end
r=int64(zeros(4));i=r;
for pe=0:15
    row=floor(pe/4)+1;col=mod(pe,4)+1;b=4*pe+1;
    r(row,col)=decode40(w(b),w(b+1));i(row,col)=decode40(w(b+2),w(b+3));
end
x=struct('real',r,'imag',i);
end
function [lo,hi]=encode40(v)
bits=uint64(mod(double(v),2^40));lo=uint32(bitand(bits,uint64(4294967295)));
h=uint32(bitand(bitshift(bits,-32),uint64(255)));
if v<0,hi=bitor(uint32(hex2dec('FFFFFF00')),h);else,hi=h;end
end
function v=decode40(lo,hi)
h=bitand(hi,uint32(255)); neg=bitget(h,8)~=0; upper=bitshift(hi,-8);
if (neg&&upper~=uint32(hex2dec('FFFFFF')))||(~neg&&upper~=0)
    error('conventional_hil_offline_tests:SignExtension','Bad 40-bit sign extension.');
end
n=double(lo)+double(h)*2^32;if neg,n=n-2^40;end;v=int64(n);
end

function p=testKnownVectors()
I=mat(int16(eye(4)*4096),int16(zeros(4)));
B=mat(int16([1 -2 3 -4;4096 -8192 12288 -16384;32767 -32768 511 -512;2048 1024 -256 128]), ...
      int16([-1 2 -3 4;-4096 8192 -12288 16384;-32768 32767 -511 512;-2048 -1024 256 -128]));
y=refInt64(I,B);
assert(isequal(y.real,int64(B.real))&&isequal(y.imag,int64(B.imag)));
ar=int16(zeros(4));ai=ar;br=ar;bi=ar;ar(1)=1;ai(1)=1;br(1)=-1;
y=refInt64(mat(ar,ai),mat(br,bi));
assert(y.real(1)==-1&&y.imag(1)==-1);
ar(1)=4097;ai(1)=0;y=refInt64(mat(ar,ai),mat(br,bi));
assert(y.real(1)==-2);
p=struct('input','Q4.12 identity and negative raw product vectors', ...
    'expected',[-1 -1 -2],'actual',[-1 -1 -2],'maxError',0, ...
    'details','Identity scaling and negative arithmetic-shift floor semantics exact.');
end
function p=testAccumulatorRange(x)
y=refInt64(x.A,x.B); peak=max([max(abs(double(y.real(:)))) max(abs(double(y.imag(:))))]);
assert(peak<2^39);assert(4*2^19<2^39);
p=struct('input',matJson(x.A,x.B),'expected',2^39,'actual',peak,'maxError',0, ...
    'details','All four-term Q4.12 outputs are below 2^21, far below signed 40-bit limit.');
end

function p=testMockAxi(x)
words=packInputs(x.A,x.B);
s=struct('index',uint32(0),'input',zeros(1,32,'uint32'),'result',zeros(1,64,'uint32'), ...
    'busy',false,'done',false,'remaining',0);
for k=1:32,s=mockWrite(s,8,uint32(k-1),15);s=mockWrite(s,4,words(k),15);end
for k=1:32,s=mockWrite(s,8,uint32(k-1),15);assert(mockRead(s,4)==words(k));end
s=mockWrite(s,0,uint32(1),1);
[s,polls]=mockWait(s,8);
assert(~s.busy&&s.done&&polls<=8);
got=zeros(1,64,'uint32');
for k=1:64,s=mockWrite(s,8,uint32(31+k),15);got(k)=mockRead(s,4);end
actual=unpackResults(got);expected=refInt64(x.A,x.B);e=diffOut(expected,actual);
assert(e==0);
p=struct('input',struct('base','0x43C00000','matrixWords',32,'resultWords',64), ...
    'expected',outJson(expected),'actual',outJson(actual),'maxError',e, ...
    'details',sprintf('Mock AXI transaction path passed in %d status polls; no UART was used.',polls));
end
function s=mockWrite(s,a,d,strb)
switch a
    case 8,s.index=d;
    case 4,if s.index<32,s.input(double(s.index)+1)=d;end
    case 0
        if bitand(strb,uint8(1))~=0 && bitand(d,uint32(1))~=0 && ~s.busy
            [A,B]=unpackInputs(s.input);s.result=packResults(refInt64(A,B));
            s.busy=true;s.done=false;s.remaining=2;
        end
end
end
function d=mockRead(s,a)
switch a
    case {0,12},d=bitor(uint32(s.busy),bitshift(uint32(s.done),1));
    case 8,d=s.index;
    case 4
        if s.index<32,d=s.input(double(s.index)+1);
        elseif s.index<96,d=s.result(double(s.index)-31);
        else,d=uint32(0);end
    otherwise,d=uint32(0);
end
end
function [s,n]=mockWait(s,limit)
for n=1:limit
    status=mockRead(s,12);[~,done]=decodeStatus(status);if done,return;end
    if s.remaining>0,s.remaining=s.remaining-1;else,s.busy=false;s.done=true;end
end
error('conventional_hil_offline_tests:MockTimeout','Mock accelerator timed out.');
end
function [busy,done]=decodeStatus(s)
if ~isa(s,'uint32')||~isscalar(s),error('conventional_hil_offline_tests:StatusType','Expected uint32 status.');end
if bitshift(s,-2)~=0,error('conventional_hil_offline_tests:StatusReserved','Reserved bits set.');end
busy=bitand(s,uint32(1))~=0;done=bitand(s,uint32(2))~=0;
if busy&&done,error('conventional_hil_offline_tests:StatusState','Busy and done both set.');end
end

function p=testTimeout()
n=0;
try,boundedPoll(@busyForever,5);error('unexpected');catch ME
    assert(strcmp(ME.identifier,'conventional_hil_offline_tests:Timeout'));
end
assert(n==5);
p=struct('input',5,'expected',5,'actual',n,'maxError',0,'details','Mock busy status stopped at finite poll limit.');
    function s=busyForever(),n=n+1;s=uint32(1);end
end
function boundedPoll(readStatus,limit)
for k=1:limit,[~,done]=decodeStatus(readStatus());if done,return;end,end
error('conventional_hil_offline_tests:Timeout','Done was not asserted within bounded poll count.');
end
function p=testMalformed()
assert(expectError(@()decodeStatus(uint32(4)),'conventional_hil_offline_tests:StatusReserved'));
assert(expectError(@()decodeStatus(uint32(3)),'conventional_hil_offline_tests:StatusState'));
assert(expectError(@()decodeStatus(uint16(0)),'conventional_hil_offline_tests:StatusType'));
assert(expectError(@()unpackResults(zeros(1,63,'uint32')),'conventional_hil_offline_tests:ResultLength'));
p=struct('input',[4 3 63],'expected','malformed status/length rejected', ...
    'actual','malformed status/length rejected','maxError',0, ...
    'details','Reserved status bits, impossible status, wrong width, and short result rejected.');
end

function p=testCleanup()
cleaned=false;
try,invoke();error('unexpected');catch ME
    assert(strcmp(ME.identifier,'conventional_hil_offline_tests:InjectedFailure'));
end
assert(cleaned);
p=struct('input','injected mock exception','expected','cleanup called','actual','cleanup called', ...
    'maxError',0,'details','onCleanup released a mock resource after exception.');
    function invoke()
        guard=onCleanup(@mark); %#ok<NASGU>
        error('conventional_hil_offline_tests:InjectedFailure','Mock transport failure.');
    end
    function mark(),cleaned=true;end
end
function p=testNoSerialApis(root)
s=[fileread(fullfile(root,'conventional_hil_test.m')) ...
    fileread(fullfile(root,'conventional_hil_offline_tests.m')) ...
    fileread(fullfile(root,'conventional_hil_protocol.m')) ...
    fileread(fullfile(root,'conventional_hil_exchange.m'))];
assert(isempty(regexp(s,'serialport\s*\(|seriallist\s*\(','once')));
p=struct('input','offline source scan','expected','no serial-port API call','actual','no serial-port API call', ...
    'maxError',0,'details','Offline harness has no serial object construction or enumeration calls.');
end
function p=testHilExplicitPort()
ok=false;
try,conventional_hil_run_uart(struct());catch ME
    ok=strcmp(ME.identifier,'conventional_hil_run_uart:Config');
end
assert(ok);
p=struct('input','HIL helper called without a named port','expected','reject before I/O', ...
    'actual','reject before I/O','maxError',0,'details','Missing-port validation tested; serialport was never constructed.');
end
function p=testReporting(runDir)
d=fullfile(runDir,'reporting_smoke');mkdir(d);
csv=fullfile(d,'smoke.csv');matf=fullfile(d,'smoke.mat');md=fullfile(d,'smoke.md');
t=table({'case'},{'PASS'},0,'VariableNames',{'TestId','Status','MaxAbsError'});writetable(t,csv);
x=struct('TestId','case','Status','PASS','MaxAbsError',0);save(matf,'x');
fid=fopen(md,'wt');if fid<0,error('report open');end
g=onCleanup(@()fclose(fid));fprintf(fid,'PASS\n');clear g;
y=readtable(csv,'TextType','string');z=load(matf,'x');
assert(height(y)==1&&y.Status(1)=="PASS"&&z.x.MaxAbsError==0&&exist(md,'file')==2);
p=struct('input','CSV/MAT/Markdown','expected','write/read pass','actual','write/read pass', ...
    'maxError',0,'details','Smoke artifacts stayed inside unique run directory.');
end

function p=testHeterogeneousResultCsv(runDir)
reportDir=fullfile(runDir,'heterogeneous_reporting');mkdir(reportDir);
prototype=struct('TestId','','Category','','Seed',NaN,'Status','','InputJSON','', ...
    'ExpectedJSON','','ActualJSON','','MaxAbsError',NaN,'ExecutionSeconds',NaN, ...
    'UARTRoundTripSeconds',NaN,'FPGAComputeSeconds',NaN,'ErrorDetails','', ...
    'ExecutionMode','','DiagnosticValue',[]);
rows=repmat(prototype,2,1);
rows(1).TestId='a';rows(1).Category='physical HIL';rows(1).Seed=uint32(17);
rows(1).Status='PASS';rows(1).InputJSON='{"A":[1]}';rows(1).ExpectedJSON='{"y":1}';
rows(1).ActualJSON='{"y":1}';rows(1).MaxAbsError=int64(0);rows(1).ExecutionSeconds=0.125;
rows(1).UARTRoundTripSeconds=0.25;rows(1).FPGAComputeSeconds=NaN;
rows(1).ErrorDetails='';rows(1).ExecutionMode='hil';rows(1).DiagnosticValue=uint8(9);
rows(2).TestId=["case-B","alias"];rows(2).Category=uint8([2 3]);
rows(2).Seed=uint32([18 19]);rows(2).Status=int16([1 2]);
rows(2).InputJSON=int16([1 2;3 4]);rows(2).ExpectedJSON=struct('nested',uint8([4 5]));
rows(2).ActualJSON=complex([1 2],[3 4]);rows(2).MaxAbsError=uint64(0);
rows(2).ExecutionSeconds=0.5;rows(2).UARTRoundTripSeconds=NaN;rows(2).FPGAComputeSeconds=[];
rows(2).ErrorDetails=["line one";"line two"];rows(2).ExecutionMode=["offline";"synthetic"];
rows(2).DiagnosticValue=struct('samples',[2 3]);

csvPath=fullfile(reportDir,'test_results.csv');
fixtureHashes=struct('Path',{'synthetic_fixture'},'SHA256',{'0123456789abcdef'});
fixtureResults=struct('mode','hil','status','FAIL','physicalHardwareValidated',false, ...
    'physicalSerialAccessed',false,'passCount',1,'failCount',1,'runDirectory',reportDir, ...
    'testResults',rows,'sourceHashes',fixtureHashes,'fpgaComputeLatencyAvailable',false);
fixtureConfig=struct('mode','offline_fixture','port','not-opened','baudRate',115200, ...
    'dataBits',8,'parity','none','stopBits',1,'flowControl','none', ...
    'timeoutSeconds',5,'seed',17,'requestedTestCount',2, ...
    'hardwareOperation','synthetic artifact writer regression');
conventional_hil_write_uart_artifacts(reportDir,fixtureResults,fixtureConfig,fixtureHashes);
T=conventional_hil_results_table(rows);
opts=detectImportOptions(csvPath);opts=setvartype(opts,opts.VariableNames,'string');
readback=readtable(csvPath,opts);
matData=load(fullfile(reportDir,'hil_results.mat'),'results','configuration','hashes');
summary=fileread(fullfile(reportDir,'SUMMARY.md'));
manifest=fileread(fullfile(reportDir,'source_hashes.sha256'));
assert(height(readback)==2,'CSV must contain one row per test.');
assert(isequal(T.Properties.VariableNames,{'TestId','Category','Seed','Status', ...
    'InputJSON','ExpectedJSON','ActualJSON','MaxAbsError','ExecutionSeconds', ...
    'UARTRoundTripSeconds','FPGAComputeSeconds','ErrorDetails','ExecutionMode', ...
    'AdditionalFieldsJSON'}),'CSV must use the explicit result schema.');
assert(contains(readback.TestId(2),'case-B')&&contains(readback.TestId(2),'alias'));
assert(contains(readback.Seed(2),'18')&&contains(readback.Seed(2),'19'));
assert(contains(readback.ActualJSON(2),'real')&&contains(readback.ActualJSON(2),'imag'));
assert(contains(readback.AdditionalFieldsJSON(2),'DiagnosticValue'));
assert(isequaln(matData.results.testResults,rows),'MAT file must preserve raw heterogeneous values.');
assert(contains(summary,'case-B')&&contains(summary,'DiagnosticValue')&&contains(summary,'line one'), ...
    'Summary must retain each test row and its diagnostic fields.');
assert(contains(manifest,'synthetic_fixture'),'Source hash manifest was not written.');
p=struct('input','Two result rows with variable-length text, numeric arrays, a struct and complex values', ...
    'expected','Fixed-schema CSV with one row per result and variable values preserved as text', ...
    'actual','CSV readback contains both rows and encoded heterogeneous values', ...
    'maxError',0,'details','Regression exercises the same explicit table conversion used by HIL and offline artifact writers.');
end

function yes=expectError(fn,id)
yes=false;try,fn();catch ME,yes=strcmp(ME.identifier,id);end
end
