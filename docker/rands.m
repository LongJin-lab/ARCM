function r = rands(varargin)
% Octave stand-in for the Deep Learning Toolbox function rands:
% uniform random values in [-1, 1].
r = 2*rand(varargin{:}) - 1;
end
