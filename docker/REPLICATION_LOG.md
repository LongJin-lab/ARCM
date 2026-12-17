---
venue: ICRA
year: 2024
repo: LongJin-lab__ARCM
url: https://github.com/LongJin-lab/ARCM
commit: 5ae0629
paper: Robust and Remote Center of Cyclic Motion Control for Redundant Robots with Partially Unknown Structure
languages: MATLAB (run in GNU Octave); Python (MindSpore port, broken)
ros: none
upstream_docker: none
replication_files: Dockerfile, docker/run_demo.sh, docker/run_demo.m, docker/arcm_metrics.m, docker/counted_odefun.m, docker/rands.m, docker/yyaxis.m
base_image: gnuoctave/octave:9.4.0
gpu_required: "no"
data: bundled (state_2000.mat and other MATLAB results, ZGQ comparison .mat)
demo: "Octave ode45 on unchanged main.m setup/odefun.m for 0.01 s (tool-parameter and Jacobian estimation), plus tracking/RCM metrics and the 12 plotfig_for_paper.m figures from the bundled 20 s result"
run_command: docker build -t osrr/longjin-lab__arcm:demo . && docker run --rm osrr/longjin-lab__arcm:demo
result: partial
result_detail: "fresh Octave run only 0.01 s of the 20 s task (3992 RHS evals in 239 s): d estimate -> [0 0 0.408 1] (err 5.9e-7), JeA err 0.89 -> 1.1e-6, RCM err 2.1e-6 m; bundled 20 s result: EE err max 6.0e-6 m, RCM err max 4.0e-4 m for t >= 10 s; 12 paper figures rendered; RESULT: PASS"
fixes: rands (Deep Learning Toolbox) replaced by an Octave shim; yyaxis (not in Octave) replaced by a no-op shim for yyaxis left; plotfig_for_paper.m run unchanged in a wrapper that survives its clear and prints figures headless with gnuplot; full 20 s simulation not feasible in Octave (~80 ms per RHS evaluation, ~2e-5 s steps)
image_size: 4.35 GB
build_minutes: 1
work_minutes: 80
date: "2026-12-17"
---

## Summary

ARCM is a MATLAB simulation of a 7-DoF redundant arm that tracks a cyclic "fish" path with its tool tip while
keeping a remote center of motion (RCM) on the tool fixed. The tool length is treated as unknown: tool parameters
`d` and the tool Jacobian `JeA` are estimated online by noise-suppressing neural dynamics. The code runs
unchanged in GNU Octave 9.4 with two small shims (`rands` and `yyaxis`). A fresh simulation from the `main.m`
initial state runs, but only for 0.01 s of simulated time. In that window the tool parameters converge to the
true value (`[0 0 0.408 1]`), the Jacobian estimate converges and the RCM stays within 2 µm. The full 20 s run is
out of reach in Octave: about 80 ms per RHS evaluation, with ode45 steps of about 2e-5 s because of the 1e5
gains, gives an estimated 100+ hours. The bundled 20 s result `state_2000.mat` (the input of
`plotfig_for_paper.m`) is checked numerically: tracking error at the µm level, RCM error below 0.4 mm. All 12
paper figures render headless. The result is `partial` because the full 20 s run was not reproduced, only the
first 0.01 s plus the bundled data.

## Repository

- `ARCM/Matlab/`: `main.m` (initial state, `ode45(@odefun, 0:0.01:20)`), `odefun.m` (controller, estimators,
  Kalman term, prints `t` on every call), `main_dispersed.m` (explicit Euler variant with `dt = 1e-8`),
  symbolic-expanded kinematics (`fka`, `fkb`, `Jacba`, `JEA`, `dJEA`, `ddJB`, `get_T`, ...), plotting scripts and
  bundled results (`state*.mat`, `t_span*.mat`, `ZGQ/FigureNon_PDNN_cmg_dd.mat`).
- `ARCM/Python/`: partial MindSpore port. It is not runnable: modules `fish_r_d` and `zgq` are missing,
  `ops.linalg.pinv` does not exist, and element-wise `*` is used where matrix products are meant. Not used.
- No Dockerfile, no license file, one-line README.

## Steps

1. Read the code. `main.m` calls `rands` from the MATLAB Deep Learning Toolbox. The code uses `endfunction`,
   which works in Octave. The locally available `gnuoctave/octave:9.4.0` image (Ubuntu 24.04, gnuplot, user
   `ubuntu`) is the base.
2. Probed the bundled `.mat` files in Octave: they all load. `state_2000.mat` (2001x74, 0 to 20 s) is the file
   `plotfig_for_paper.m` uses, and it holds `init_theta` and `init_rc`. `t_span.mat` (the `main_dispersed` output)
   contains NaNs.
3. Timed `odefun`: 88 ms per call. The profile is dominated by `ddJB`, `dJEA` and `dJA`: about 19k `cos` calls per
   evaluation in huge symbolic expressions. An `ode45` test reached t = 0.0101 s after about 5 min, so the
   20 s run is infeasible in Octave.
4. Wrote `docker/run_demo.m`:
   - Part A: the `main.m` initial state with a seeded RNG and the `rands` shim, then upstream `odefun.m` under
     Octave `ode45` on `0:0.001:ARCM_T`, wrapped in `docker/counted_odefun.m` to count RHS evaluations. `run_demo.sh` filters out the per-call `disp(t)` lines. A first version used `evalc` for this and was replaced, because scanners flag eval-like calls.
   - Part B: metrics (`docker/arcm_metrics.m`) for `state_2000.mat`, then `plotfig_for_paper.m` run unchanged.
5. First run failed with `'yyaxis' undefined ... not yet implemented in Octave`. Added a no-op `docker/yyaxis.m`
   (only `yyaxis left` is used). Second error: `'olddir' undefined`, because `plotfig_for_paper.m` starts with
   `clear`. The state is now passed through environment variables.
6. A quick run (`ARCM_T=0.001`) and the final default run (`ARCM_T=0.01`, 5 min) both print `RESULT: PASS`.
   All runs use `--cpus=3` and `-e NVIDIA_VISIBLE_DEVICES=void`. The build is a COPY onto the base image, with
   no compilation, so the -j3 limit was not relevant. The default run works as the non-root `ubuntu` user and
   writes to a `mktemp -d` dir, or to `$ARCM_OUT`.

## Result

```
[demo] Part A: ode45 on upstream odefun.m, t = 0..0.01 s (seed 1)
[demo]   initial d = [ 0.3290 0.3641 0.0517 0.4556], |JeA - J_true| = 8.855e-01
[demo]   3992 RHS evaluations in 239 s, state finite: 1
[demo]   final d = [ 0.0000 0.0000 0.4080 1.0000] (true [0 0 0.408 1]), |d - d_true| = 5.915e-07
[demo]   final |JeA - J(theta, d_true)| = 1.112e-06
[demo]   end-effector error 2.843e-04 m, RCM error 2.062e-06 m at t = 0.01 s
[demo] Part B: bundled state_2000.mat (2001 samples, t = 0..20 s)
[demo]   end-effector error, t >= 10 s: max 5.979e-06 m, rms 3.311e-06 m
[demo]   RCM error,          t >= 10 s: max 3.972e-04 m, rms 2.656e-04 m
[demo]   k range [0.1699, 0.5000], final d = [ -0.0001 -0.0000 0.4082 1.0000]
[demo] 12 paper figures written to /tmp/tmp.FVk94qDV5W
[demo] RESULT: PASS
```

In the rendered figures, figure 2 shows the actual path on top of the desired fish path. Figure 9 shows the RCM
x/y error oscillating within ±0.4 mm.

## How to reproduce

```bash
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/LongJin-lab__ARCM.git
cd LongJin-lab__ARCM
docker build -t osrr/longjin-lab__arcm:demo .
docker run --rm osrr/longjin-lab__arcm:demo
# keep the figures (paper_fig01..12.png) and the fresh state (fresh_state.mat):
mkdir -p out && docker run --rm -e ARCM_OUT=/out -v "$PWD/out:/out" --user "$(id -u):$(id -g)" osrr/longjin-lab__arcm:demo
# longer fresh simulation (about 5 min per 0.01 s of simulated time): -e ARCM_T=0.02
```

## Limitations / notes

- Only 0.01 s of the 20 s simulation was re-run. That window covers the convergence of the parameter and
  Jacobian estimators, which takes milliseconds with gains of 1e4 to 1e5. It does not cover the convergence of the
  tracking error, which takes about 1 s with d0 = 50 and d1 = 10, or the cyclic task. The 20 s behaviour is
  verified only from the bundled `state_2000.mat`. MATLAB with its JIT would be much faster; it was not used
  (licence).
- `odefun.m` draws `randn` noise inside the ODE right-hand side (Kalman term), so `ode45` runs are not
  repeatable across solvers or versions. The demo seeds Octave's RNG for repeatability within this image.
- Upstream observation: figure 11 of `plotfig_for_paper.m` ("end-effector error") advances the desired-path
  time by `t = t + 0.001` per sample, but `state_2000.mat` is sampled every 0.01 s. The plotted "error" therefore
  grows to about 0.19 m, while the actual error computed at the right times is below 6 µm (Part B above).
  `plotfig.m` has the reverse mismatch: it loads `state.mat`, which is sampled every 0.001 s (20001 rows), but its figure 3 advances the desired-path time by `t + 0.01` per sample.
- `main_dispersed.m` (explicit Euler with `dt = 1e-8` over 20 s, 2e9 steps) was not run. Its bundled output
  `t_span.mat` contains NaNs.
- The Python/MindSpore port does not run (see Repository) and was not used.
- `rands` shim: uniform in [-1, 1], the same distribution as the Deep Learning Toolbox function.

## Reviewer note (2026-12-17)

Partial is correct: only 0.01 s of the paper's 20 s simulation was re-run in Octave (the estimators converge in that window, but end-effector settling at about 1 s and the cyclic task are not covered); the 20 s tracking and RCM errors and the 12 figures come from the bundled `state_2000.mat`, i.e. the authors' own output, re-plotted, not reproduced. Verified in the source (ARCM/Matlab): `main.m:20` sets `T = 20; t_span = 0:0.01:T` and `plotfig_for_paper.m` loads `state_2000.mat` but advances the desired-path time by `t = t + 0.001` per sample (line 180), so its end-effector error figure is computed against the wrong reference time; `plotfig.m:92` uses `t + 0.01` with `state.mat`, which is sampled every 0.001 s; `main_dispersed.m:23` uses a 1e-8 s step over 20 s.
