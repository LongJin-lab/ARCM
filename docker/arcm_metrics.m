function m = arcm_metrics(t, state, init_theta, init_rc)
% Tracking and RCM metrics of an ARCM state trajectory (columns as in main.m).
n = numel(t);
ea = zeros(n, 3);  ec = zeros(n, 3);
set_init_theta(init_theta);
for i = 1:n
  th = state(i, 1:7)';
  [~, ~, ~, rd] = fish_rd(t(i));
  ra = fka(th);  rb = fkb(th);
  rc = rb + state(i, 15)*(ra - rb);
  ea(i, :) = (ra - rd)';
  ec(i, :) = (rc - init_rc)';
end
na = sqrt(sum(ea.^2, 2));  nc = sqrt(sum(ec.^2, 2));
late = t >= t(end)/2;
m.ee_max_late = max(na(late));
m.ee_rms_late = sqrt(mean(na(late).^2));
m.rcm_max_late = max(nc(late));
m.rcm_rms_late = sqrt(mean(nc(late).^2));
m.ee_final = na(end);
m.rcm_final = nc(end);
m.k_range = [min(state(:, 15)), max(state(:, 15))];
m.d_final = state(end, 17:20);
m.max_abs_theta = max(abs(state(:, 1:7)(:)));
m.finite = all(isfinite(state(:)));
end

function set_init_theta(v)
global init_theta
init_theta = v;
end
