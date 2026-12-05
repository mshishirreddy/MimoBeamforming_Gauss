function H = rayleigh_channel(Nr, Nt)
%RAYLEIGH_CHANNEL iid flat Rayleigh channel with E|H(i,j)|^2=1.
if Nr < 1 || Nt < 1 || Nr ~= floor(Nr) || Nt ~= floor(Nt)
    error('rayleigh_channel:Dimension','Nr and Nt must be positive integers.');
end
H = (randn(Nr,Nt)+1i*randn(Nr,Nt))/sqrt(2);
end
