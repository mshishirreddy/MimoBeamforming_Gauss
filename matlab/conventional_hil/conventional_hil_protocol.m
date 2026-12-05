function varargout = conventional_hil_protocol(action, varargin)
%CONVENTIONAL_HIL_PROTOCOL CFP1 packet and register-word codec.
% This file is pure MATLAB and has no serial, board, or Gauss-project calls.

if isstring(action), action = char(action); end
switch lower(action)
    case 'encoderequest'
        varargout{1} = encodeRequest(varargin{1}, varargin{2}, varargin{3});
    case 'decoderequest'
        [varargout{1:nargout}] = decodeRequest(varargin{1});
    case 'encoderesponse'
        varargout{1} = encodeResponse(varargin{1}, varargin{2}, varargin{3});
    case 'parseresponse'
        if numel(varargin) >= 2
            varargout{1} = parseResponse(varargin{1}, varargin{2});
        else
            varargout{1} = parseResponse(varargin{1}, []);
        end
    case 'crc16'
        varargout{1} = crc16(varargin{1});
    case 'resultstowords'
        varargout{1} = resultsToWords(varargin{1});
    case 'wordstoresults'
        varargout{1} = wordsToResults(varargin{1});
    case 'reference'
        varargout{1} = fixedPointReference(varargin{1},varargin{2});
    otherwise
        error('conventional_hil_protocol:BadAction','Unknown protocol action: %s',action);
end
end

function frame = encodeRequest(sequence,A,B)
validateMatrix(A,'A'); validateMatrix(B,'B');
if ~isscalar(sequence) || ~isfinite(double(sequence)) || ...
        double(sequence) < 0 || double(sequence) > 65535 || double(sequence) ~= floor(double(sequence))
    error('conventional_hil_protocol:Sequence','Sequence must be an unsigned 16-bit integer.');
end
payload = zeros(1,128,'uint8'); n=1;
for m=1:2
    if m==1, x=A; else, x=B; end
    for r=1:4
        for c=1:4
            payload(n:n+1)=le16bytes(x.real(r,c));
            payload(n+2:n+3)=le16bytes(x.imag(r,c));
            n=n+4;
        end
    end
end
frame = makeFrame(uint8(1),uint16(sequence),uint8(0),payload);
end

function varargout = decodeRequest(frame)
h=parseHeaderAndCrc(frame,uint8(1),[]);
if h.status~=0 || h.reserved~=0
    error('conventional_hil_protocol:RequestFlags','Request status/reserved bytes must be zero.');
end
if h.payloadLength~=128
    error('conventional_hil_protocol:RequestLength','Request payload must contain exactly 128 bytes.');
end
p=h.payload; ar=zeros(4,'int16'); ai=ar; br=ar; bi=ar; n=1;
for m=1:2
    for r=1:4
        for c=1:4
            rv=fromLE16(p(n:n+1)); iv=fromLE16(p(n+2:n+3)); n=n+4;
            if m==1, ar(r,c)=rv; ai(r,c)=iv; else, br(r,c)=rv; bi(r,c)=iv; end
        end
    end
end
A=struct('real',ar,'imag',ai); B=struct('real',br,'imag',bi);
if nargout<=1
    varargout{1}=struct('sequence',h.sequence,'A',A,'B',B);
else
    varargout{1}=A; varargout{2}=B;
    if nargout>=3, varargout{3}=h.sequence; end
end
end

function frame = encodeResponse(sequence,status,words)
if ~isscalar(status) || ~isfinite(double(status)) || double(status)<0 || ...
        double(status)>255 || double(status)~=floor(double(status))
    error('conventional_hil_protocol:Status','Status must be an unsigned byte.');
end
if ~isscalar(sequence) || ~isfinite(double(sequence)) || double(sequence)<0 || ...
        double(sequence)>65535 || double(sequence)~=floor(double(sequence))
    error('conventional_hil_protocol:Sequence','Sequence must be an unsigned 16-bit integer.');
end
if status==0
    if ~isa(words,'uint32') || numel(words)~=64
        error('conventional_hil_protocol:ResultWords','A success response requires 64 uint32 result words.');
    end
    payload=zeros(1,256,'uint8');
    for k=1:64, payload((k-1)*4+(1:4))=le32bytes(words(k)); end
else
    if ~isempty(words), error('conventional_hil_protocol:ErrorPayload','Error responses must have no payload.'); end
    payload=zeros(1,0,'uint8');
end
frame=makeFrame(uint8(hex2dec('81')),uint16(sequence),uint8(status),payload);
end

function response = parseResponse(frame,expectedSequence)
h=parseHeaderAndCrc(frame,uint8(hex2dec('81')),expectedSequence);
if h.reserved~=0, error('conventional_hil_protocol:Reserved','Response reserved byte must be zero.'); end
if h.status==0
    if h.payloadLength~=256
        error('conventional_hil_protocol:ResponseLength','Successful response payload must contain 256 bytes.');
    end
    words=zeros(1,64,'uint32');
    for k=1:64, words(k)=fromLE32(h.payload((k-1)*4+(1:4))); end
    result=wordsToResults(words);
else
    if h.status>7
        error('conventional_hil_protocol:UnexpectedStatus','Response contains an unknown device status code.');
    end
    if h.payloadLength~=0
        error('conventional_hil_protocol:ErrorPayload','Error response must have an empty payload.');
    end
    words=zeros(1,0,'uint32');
    result=struct('real',int64(zeros(4)),'imag',int64(zeros(4)));
end
response=struct('sequence',h.sequence,'status',h.status,'payloadLength',h.payloadLength, ...
    'words',words,'result',result,'rawFrame',uint8(frame(:).'));
end

function h=parseHeaderAndCrc(frame,expectedType,expectedSequence)
if ~isa(frame,'uint8'), error('conventional_hil_protocol:FrameType','Frame must be uint8 bytes.'); end
b=uint8(frame(:).');
if numel(b)<14, error('conventional_hil_protocol:FrameLength','Frame is shorter than header plus CRC.'); end
if ~isequal(b(1:4),uint8('CF4X')), error('conventional_hil_protocol:Magic','Bad frame magic.'); end
if b(5)~=1, error('conventional_hil_protocol:Version','Unsupported protocol version.'); end
if b(6)~=expectedType, error('conventional_hil_protocol:Type','Unexpected message type.'); end
sequence=fromLE16u(b(7:8)); payloadLength=fromLE16u(b(9:10));
if payloadLength>256, error('conventional_hil_protocol:ResponseLength','Payload exceeds protocol maximum.'); end
if numel(b)~=12+double(payloadLength)+2
    error('conventional_hil_protocol:FrameLength','Frame byte count does not match declared payload length.');
end
if ~isempty(expectedSequence) && sequence~=uint16(expectedSequence)
    error('conventional_hil_protocol:SequenceMismatch','Response sequence does not match request.');
end
crcExpected=fromLE16u(b(end-1:end));
crcActual=crc16(b(1:end-2));
if crcActual~=crcExpected, error('conventional_hil_protocol:CRC','CRC-16/CCITT-FALSE mismatch.'); end
h=struct('sequence',sequence,'payloadLength',payloadLength,'status',b(11), ...
    'reserved',b(12),'payload',b(13:12+double(payloadLength)));
end

function frame=makeFrame(messageType,sequence,status,payload)
payload=uint8(payload(:).');
frame=zeros(1,12+numel(payload)+2,'uint8');
frame(1:4)=uint8('CF4X'); frame(5)=uint8(1); frame(6)=messageType;
frame(7:8)=le16bytes(sequence); frame(9:10)=le16bytes(uint16(numel(payload)));
frame(11)=status; frame(12)=uint8(0);
frame(13:12+numel(payload))=payload;
crc=crc16(frame(1:end-2)); frame(end-1:end)=le16bytes(crc);
end

function crc=crc16(bytes)
bytes=uint8(bytes(:).'); crc=uint16(hex2dec('FFFF')); polynomial=uint16(hex2dec('1021'));
for k=1:numel(bytes)
    crc=bitxor(crc,bitshift(uint16(bytes(k)),8));
    for bit=1:8
        if bitget(crc,16), crc=bitxor(bitshift(crc,1),polynomial); else, crc=bitshift(crc,1); end
    end
end
end

function words=resultsToWords(x)
if ~isstruct(x)||~all(isfield(x,{'real','imag'}))||~isequal(size(x.real),[4 4])||~isequal(size(x.imag),[4 4])
    error('conventional_hil_protocol:ResultShape','Expected 4-by-4 real and imaginary accumulators.');
end
words=zeros(1,64,'uint32');
for r=1:4
    for c=1:4
        pe=(r-1)*4+c-1; base=4*pe+1;
        [words(base),words(base+1)]=encode40(x.real(r,c));
        [words(base+2),words(base+3)]=encode40(x.imag(r,c));
    end
end
end

function x=wordsToResults(words)
if ~isa(words,'uint32')||numel(words)~=64
    error('conventional_hil_protocol:ResultWords','Expected 64 uint32 output register words.');
end
r=int64(zeros(4)); i=r;
for pe=0:15
    row=floor(pe/4)+1; col=mod(pe,4)+1; base=4*pe+1;
    r(row,col)=decode40(words(base),words(base+1));
    i(row,col)=decode40(words(base+2),words(base+3));
end
x=struct('real',r,'imag',i);
end

function [lo,hi]=encode40(value)
value=int64(value); raw=uint64(mod(double(value),2^40));
lo=uint32(bitand(raw,uint64(4294967295))); high8=uint32(bitand(bitshift(raw,-32),uint64(255)));
if value<0, hi=bitor(uint32(hex2dec('FFFFFF00')),high8); else, hi=high8; end
end

function value=decode40(lo,hi)
high8=bitand(hi,uint32(255)); negative=bitget(high8,8)~=0; upper=bitshift(hi,-8);
if (negative && upper~=uint32(hex2dec('FFFFFF'))) || (~negative && upper~=0)
    error('conventional_hil_protocol:SignExtension','40-bit output high word is not correctly sign-extended.');
end
raw=uint64(lo)+bitshift(uint64(high8),32);
if negative, value=int64(raw)-int64(1099511627776); else, value=int64(raw); end
end

function validateMatrix(x,label)
if ~isstruct(x)||~all(isfield(x,{'real','imag'}))||~isa(x.real,'int16')||~isa(x.imag,'int16')|| ...
        ~isequal(size(x.real),[4 4])||~isequal(size(x.imag),[4 4])
    error('conventional_hil_protocol:MatrixShape','%s must contain signed int16 4-by-4 real and imag arrays.',label);
end
end

function out=fixedPointReference(A,B)
validateMatrix(A,'A'); validateMatrix(B,'B');
out=struct('real',int64(zeros(4)),'imag',int64(zeros(4)));
for row=1:4
    for column=1:4
        sumReal=int64(0); sumImag=int64(0);
        for k=1:4
            ar=int64(A.real(row,k)); ai=int64(A.imag(row,k));
            br=int64(B.real(k,column)); bi=int64(B.imag(k,column));
            termReal=idivide(ar*br-ai*bi,int64(4096),'floor');
            termImag=idivide(ar*bi+ai*br,int64(4096),'floor');
            sumReal=sumReal+termReal; sumImag=sumImag+termImag;
        end
        out.real(row,column)=wrapSigned40(sumReal);
        out.imag(row,column)=wrapSigned40(sumImag);
    end
end
end

function value=wrapSigned40(value)
modulus=int64(1099511627776); half=int64(549755813888);
value=mod(value,modulus);
if value>=half, value=value-modulus; end
end

function b=le16bytes(v)
if isa(v,'int16'), u=typecast(v,'uint16'); else, u=uint16(v); end
b=uint8([bitand(u,uint16(255)),bitshift(u,-8)]);
end
function b=le32bytes(v)
u=uint32(v); b=uint8([bitand(u,uint32(255)),bitand(bitshift(u,-8),uint32(255)), ...
    bitand(bitshift(u,-16),uint32(255)),bitshift(u,-24)]);
end
function v=fromLE16(b)
v=typecast(fromLE16u(b),'int16');
end
function v=fromLE16u(b)
v=bitor(uint16(b(1)),bitshift(uint16(b(2)),8));
end
function v=fromLE32(b)
v=bitor(uint32(b(1)),bitshift(uint32(b(2)),8));
v=bitor(v,bitshift(uint32(b(3)),16)); v=bitor(v,bitshift(uint32(b(4)),24));
end
