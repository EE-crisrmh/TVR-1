clear; clc; close all;

ctrl = LQR_Obj('NonLinear_sim_val_H123W8.csv', 0.055);

ctrl.theta_max     = deg2rad(2);
ctrl.theta_dot_max = deg2rad(8);
ctrl.u_max         = deg2rad(5);
ctrl.tau = 0.04;
ctrl = ctrl.computeGainTable();

gust_events = [0.45, 0.75,  6.0;
               1.15, 1.45, -6.0];

rng(42);
% ICM-42688-P specific values
gyro_noise_std = deg2rad(0.045);
gyro_bias      = deg2rad(0.5);

dt = 0.002;
t  = (ctrl.t_start:dt:ctrl.t_end)';
N  = length(t);

theta     = zeros(N, 1);
theta_dot = zeros(N, 1);
delta     = zeros(N, 1);
delta_est = zeros(N, 1);
u_cmd_log = zeros(N, 1);
v_log     = zeros(N, 1);
vw_log    = zeros(N, 1);

theta(1) = deg2rad(2.5);

for k = 1:N-1
    tk = t(k);

    % Interpolate vehicle properties at time tk
    p = ctrl.getPlantAt(tk);
    v_log(k) = p.v;

    vw = 0;
    for g_idx = 1:size(gust_events, 1)
        if tk >= gust_events(g_idx, 1) && tk <= gust_events(g_idx, 2)
            vw = gust_events(g_idx, 3);
        end
    end
    vw_log(k) = vw;

    v_air = hypot(p.v, vw);
    q_dyn = 0.5 * ctrl.rho * v_air^2;

    if p.v > 1.0
        alpha_eff = theta(k) + atan2(vw, p.v);
    else
        alpha_eff = theta(k);
    end

    % Simulated LQR Controller
    theta_dot_meas = theta_dot(k) + gyro_bias + gyro_noise_std * randn();
    [u_cmd, delta_est(k+1)] = ctrl.stepController(v_air, theta(k), theta_dot_meas, delta_est(k), dt);
    u_cmd_log(k) = u_cmd;

    % Physical servo + gimbal clamps
    err = u_cmd - delta(k);
    if abs(err) < ctrl.deadband
        delta_dot = 0;
    else
        delta_dot = err / ctrl.tau;
    end
    delta_dot = max(-ctrl.max_slew, min(ctrl.max_slew, delta_dot));
    delta(k+1) = max(-ctrl.max_def, min(ctrl.max_def, delta(k) + delta_dot * dt));

    % Nonlinear Rigid-Body Rotational Dynamics
    tau_TVC  = p.T * p.l_TVC * sin(delta(k));
    tau_aero = -q_dyn * ctrl.S_ref * ctrl.C_Na * p.SM * sin(alpha_eff);
    tau_damp = -q_dyn * ctrl.S_ref * ctrl.D * ctrl.C_mq * (ctrl.D / (2 * max(v_air, 1))) * theta_dot(k);

    theta_ddot = (tau_TVC + tau_aero + tau_damp) / p.I;

    theta_dot(k+1) = theta_dot(k) + theta_ddot * dt;
    theta(k+1)     = theta(k) + theta_dot(k+1) * dt;
end
v_log(end) = ctrl.v_csv(end);

% Plots
figure('Name', 'Nonlinear TVC Boost Replay (Gust Schedule)', 'Position', [100, 100, 1050, 800]);

subplot(4, 1, 1);
plot(t, rad2deg(theta), 'LineWidth', 1.6); hold on; grid on;
yline(0, 'k--', 'Target (0°)', 'HandleVisibility', 'off');
ylabel('Attitude \theta [deg]');
title(sprintf('Nonlinear Boost Replay: Configurable Wind Gusts + Recovery (\\theta_{max} = %.0f°)', ...
      rad2deg(ctrl.theta_max)));

subplot(4, 1, 2);
plot(t, rad2deg(delta), 'LineWidth', 1.6, 'DisplayName', 'True Gimbal'); hold on; grid on;
plot(t, rad2deg(u_cmd_log), '--', 'LineWidth', 1.0, 'DisplayName', 'Clamped Cmd');
yline(rad2deg(ctrl.max_def), 'r--', 'HandleVisibility', 'off');
yline(-rad2deg(ctrl.max_def), 'r--', 'HandleVisibility', 'off');
ylabel('Gimbal \delta [deg]');
legend('Location', 'best');

subplot(4, 1, 3);
slew_dps = [0; diff(rad2deg(delta)) ./ dt];
plot(t, slew_dps, 'LineWidth', 1.3); hold on; grid on;
yline(rad2deg(ctrl.max_slew), 'r--', '300 deg/s Rated Limit');
yline(-rad2deg(ctrl.max_slew), 'r--', 'HandleVisibility', 'off');
ylabel('Slew Rate [deg/s]');

subplot(4, 1, 4);
plot(t, vw_log, 'LineWidth', 1.6, 'Color', [0.85, 0.33, 0.1]); grid on;
ylim([-8, 8]);
ylabel('Crosswind [m/s]');
xlabel('Time [s]');
