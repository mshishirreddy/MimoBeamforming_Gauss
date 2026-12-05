function z = linear_equalize(gReceiver, y)
%LINEAR_EQUALIZE Matched-filter/MRC combining and scalar equalization.
gReceiver = gReceiver(:);
if isempty(gReceiver) || size(y,1) ~= numel(gReceiver)
    error('linear_equalize:Dimension','Receiver channel and received vector dimensions do not match.');
end
denominator = real(gReceiver'*gReceiver);
if denominator <= 0
    error('linear_equalize:ZeroChannel','Receiver effective channel must be nonzero.');
end
z = (gReceiver'*y)/denominator;
end
