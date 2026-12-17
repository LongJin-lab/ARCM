% ARCM replication demo (GNU Octave, headless).
%  Part A: fresh short simulation of ARCM/Matlab/main.m (same initial state,
%          same upstream odefun.m, Octave ode45) over ARCM_T seconds.
%  Part B: metrics and figures from the bundled 20 s result state_2000.mat
%          that ARCM/Matlab/plotfig_for_paper.m plots for the paper.
% Environment: ARCM_ROOT (repo root), ARCM_OUT (output dir), ARCM_T, ARCM_SEED.
warning('off', 'all');
root = getenv('ARCM_ROOT');  if isempty(root), root = '/opt/ARCM'; end
out  = getenv('ARCM_OUT');   if isempty(out), out = tempname(); end
Tsim = str2double(getenv('ARCM_T'));     if isnan(Tsim), Tsim = 0.01; end
seed = str2double(getenv('ARCM_SEED'));  if isnan(seed), seed = 1; end
if ~exist(out, 'dir'), mkdir(out); end
mdir = fullfile(root, 'ARCM', 'Matlab');
addpath(fullfile(root, 'docker'));
addpath(mdir);
d_true = [0; 0; 0.408; 1];   % tool parameters used by fka.m/P81.m (51/125 m)
ok = true;

%% Part A: fresh simulation
global init_theta init_rc
rand('seed', seed);  randn('seed', seed);
init_theta = [-0.0000,-0.785472,-0.00,-2.35425,-0.0000,1.57164,0.785465]';
dq = zeros(7, 1);   ddq = zeros(7, 1);
k = 0.5;   dk = 0;   ddk = 0;
lambda1 = 0.1*rands(3, 1);   lambda2 = 0.1*rands(3, 1);
JeA = Jacba(init_theta) + 0.3*rands(3, 7);
ra = fka(init_theta);  rb = fkb(init_theta);
init_rc = rb + k*(ra - rb);
d = [rand(); rand(); rand(); rand()];
X = [ddq; ddk; lambda1; lambda2];
init_state = [init_theta; dq; k; dk; d; X; zeros(4, 1); zeros(14, 1); reshape(JeA, 21, 1); 0.01];
printf('[demo] Part A: ode45 on upstream odefun.m, t = 0..%g s (seed %d)\n', Tsim, seed);
printf('[demo]   initial d = [%s], |JeA - J_true| = %.3e\n', sprintf(' %.4f', d), ...
       norm(JeA - JEA(init_theta, d_true), 'fro'));
tic;
global ARCM_NRHS
ARCM_NRHS = 0;
[t_sample, state] = ode45(@counted_odefun, 0:0.001:Tsim, init_state);
el = toc;
nrhs = ARCM_NRHS;
dA = state(end, 17:20)';
JeA_end = reshape(state(end, 53:73), 3, 7);
eJ = norm(JeA_end - JEA(state(end, 1:7)', d_true), 'fro');
mA = arcm_metrics(t_sample, state, init_theta, init_rc);
printf('[demo]   %d RHS evaluations in %.0f s, state finite: %d\n', nrhs, el, mA.finite);
printf('[demo]   final d = [%s] (true [0 0 0.408 1]), |d - d_true| = %.3e\n', sprintf(' %.4f', dA), norm(dA - d_true));
printf('[demo]   final |JeA - J(theta, d_true)| = %.3e\n', eJ);
printf('[demo]   end-effector error %.3e m, RCM error %.3e m at t = %g s\n', mA.ee_final, mA.rcm_final, t_sample(end));
okA = mA.finite && norm(dA - d_true) < 1e-2;
ok = ok && okA;
save('-mat7-binary', fullfile(out, 'fresh_state.mat'), 't_sample', 'state', 'init_theta', 'init_rc');

%% Part B: bundled paper result
S = load(fullfile(mdir, 'state_2000.mat'));
mB = arcm_metrics(S.t_sample, S.state, S.init_theta, S.init_rc);
printf('[demo] Part B: bundled state_2000.mat (%d samples, t = 0..%g s)\n', numel(S.t_sample), S.t_sample(end));
printf('[demo]   end-effector error, t >= 10 s: max %.3e m, rms %.3e m\n', mB.ee_max_late, mB.ee_rms_late);
printf('[demo]   RCM error,          t >= 10 s: max %.3e m, rms %.3e m\n', mB.rcm_max_late, mB.rcm_rms_late);
printf('[demo]   k range [%.4f, %.4f], final d = [%s]\n', mB.k_range, sprintf(' %.4f', mB.d_final));
okB = mB.finite && mB.ee_max_late < 1e-4 && mB.rcm_max_late < 1e-3 && norm(mB.d_final' - d_true) < 1e-2;
ok = ok && okB;

%% Figures of plotfig_for_paper.m (run unchanged; it clears the workspace)
setenv('ARCM_OK', num2str(ok));
graphics_toolkit('gnuplot');
set(0, 'defaultfigurevisible', 'off');
setenv('ARCM_OUT', out);
cd(mdir);
run(fullfile(mdir, 'plotfig_for_paper.m'));
out = getenv('ARCM_OUT');
cd(out);
figs = sort(get(0, 'children'));
for i = 1:numel(figs)
  print(figs(i), fullfile(out, sprintf('paper_fig%02d.png', get(figs(i), 'number'))), '-dpng');
end
printf('[demo] %d paper figures written to %s\n', numel(figs), out);
close('all');
if str2double(getenv('ARCM_OK'))
  printf('[demo] RESULT: PASS\n');
else
  printf('[demo] RESULT: FAIL\n');
  exit(1);
end
