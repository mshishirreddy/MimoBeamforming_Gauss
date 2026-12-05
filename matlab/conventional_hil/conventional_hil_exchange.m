function exchange = conventional_hil_exchange(transport,sequence,A,B,timeoutSeconds)
%CONVENTIONAL_HIL_EXCHANGE Packet exchange over an injected byte transport.
% The transport must provide writeSome(uint8)->count and readSome(max)->numeric bytes.
% This function contains no serial-port creation or enumeration.

if ~isstruct(transport)||~all(isfield(transport,{'writeSome','readSome'}))|| ...
        ~isa(transport.writeSome,'function_handle')||~isa(transport.readSome,'function_handle')
    error('conventional_hil_exchange:Transport','Transport requires writeSome and readSome function handles.');
end
if ~isscalar(timeoutSeconds)||~isfinite(timeoutSeconds)||timeoutSeconds<=0
    error('conventional_hil_exchange:Timeout','TimeoutSeconds must be a positive finite scalar.');
end

request=conventional_hil_protocol('encodeRequest',sequence,A,B);
started=tic;
writeAll(transport,request,timeoutSeconds);
rxTimer=tic;
header=readExact(transport,12,remaining(timeoutSeconds,rxTimer));
payloadLength=double(header(9))+256*double(header(10));
if payloadLength>256
    error('conventional_hil_exchange:ResponseLength','Response declares %d payload bytes; maximum is 256.',payloadLength);
end
tail=readExact(transport,payloadLength+2,remaining(timeoutSeconds,rxTimer));
frame=[header tail];
response=conventional_hil_protocol('parseResponse',frame,sequence);
exchange=struct('requestBytes',request,'responseBytes',frame,'response',response, ...
    'wireRoundTripSeconds',toc(started));
end

function writeAll(transport,bytes,timeoutSeconds)
t=tic; sent=0;
while sent<numel(bytes)
    count=transport.writeSome(bytes(sent+1:end));
    if ~isscalar(count)||~isfinite(double(count))||count<0||count>numel(bytes)-sent||count~=floor(count)
        error('conventional_hil_exchange:WriteCount','Transport returned an invalid write count.');
    end
    sent=sent+double(count);
    if sent<numel(bytes)
        if toc(t)>=timeoutSeconds,error('conventional_hil_exchange:WriteTimeout','Timed out after sending %d of %d request bytes.',sent,numel(bytes));end
        pause(0.001);
    end
end
end

function bytes=readExact(transport,count,timeoutSeconds)
if timeoutSeconds<=0,error('conventional_hil_exchange:ReadTimeout','Timed out waiting for response bytes.');end
t=tic; bytes=zeros(1,count,'uint8'); received=0;
while received<count
    chunk=transport.readSome(count-received);
    if ~isnumeric(chunk)||~isvector(chunk)||numel(chunk)>count-received
        error('conventional_hil_exchange:ReadData', ...
            'Transport read must return a numeric vector containing at most %d response bytes.',count-received);
    end
    if ~isreal(chunk)
        error('conventional_hil_exchange:ReadData', ...
            'Transport returned invalid byte values; expected real, finite integers in [0,255].');
    end
    values=double(chunk(:));
    if any(~isfinite(values))||any(values~=fix(values))||any(values<0)||any(values>255)
        error('conventional_hil_exchange:ReadData', ...
            'Transport returned invalid byte values; expected real, finite integers in [0,255].');
    end
    if ~isempty(chunk)
        chunk=uint8(reshape(values,1,[]));
        bytes(received+(1:numel(chunk)))=chunk; received=received+numel(chunk);
    else
        if toc(t)>=timeoutSeconds,error('conventional_hil_exchange:ReadTimeout','Timed out after receiving %d of %d response bytes.',received,count);end
        pause(0.001);
    end
end
end

function seconds=remaining(limit,timer)
seconds=limit-toc(timer);
if seconds<=0,error('conventional_hil_exchange:ReadTimeout','Timed out while reading the response frame.');end
end
