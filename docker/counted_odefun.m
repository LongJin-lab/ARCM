function ds = counted_odefun(t, s)
% Calls the upstream odefun.m and counts right-hand-side evaluations.
global ARCM_NRHS
ARCM_NRHS = ARCM_NRHS + 1;
ds = odefun(t, s);
end
