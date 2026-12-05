function alignment = phase_invariant_alignment(wReference,wCandidate)
%PHASE_INVARIANT_ALIGNMENT Compare normalized complex vectors up to phase.
a=wReference(:); b=wCandidate(:);
if isempty(a) || numel(a)~=numel(b) || any(~isfinite(real([a;b]))) || ...
        any(~isfinite(imag([a;b]))) || norm(a)<=eps || norm(b)<=eps
    error('phase_invariant_alignment:Input','Vectors must be finite, nonzero and equally sized.');
end
a=a/norm(a); b=b/norm(b);
alignment=abs(a'*b);
alignment=min(1,max(0,real(alignment)));
end
