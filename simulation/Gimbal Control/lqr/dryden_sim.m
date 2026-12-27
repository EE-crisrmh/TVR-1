clear; clc; close all;

ctrl = LQR_Obj('NonLinear_sim_val_H123W8.csv', 0.055);
ctrl.theta_max     = deg2rad(3);
ctrl.theta_dot_max = deg2rad(15);
ctrl.u_max         = deg2rad(5);
ctrl = ctrl.computeGainTable();


% Dryden Turbulence Settings
sigma_v     = 2.0;
L_v         = 30.0;
v_wind_mean = 0.0;
n_runs      = 20;

% ICM-42688-P specific values
gyro_noise_std = deg2rad(0.045);
gyro_bias      = deg2rad(0.5);

dt = 0.002;
t  = (ctrl.t_start:dt:ctrl.t_end)';
N  = length(t);

theta_all = zeros(N, n_runs);
delta_all = zeros(N, n_runs);
slew_all  = zeros(N, n_runs);
vw_all    = zeros(N, n_runs);
cmd_all   = zeros(N, n_runs);

for r = 1:n_runs
    rng(100 + r);  % Reproducible distinct seed per run

    theta     = zeros(N, 1);
    theta_dot = zeros(N, 1);
    delta     = zeros(N, 1);
    delta_est = zeros(N, 1);
    u_cmd_log = zeros(N, 1);
    vw_log    = zeros(N, 1);

    x_d1 = 0;
    x_d2 = 0;

    theta(1) = deg2rad(2.5);

    for k = 1:N-1
        tk = t(k);

        % Interpolate vehicle properties at time tk
        p = ctrl.getPlantAt(tk);

        % Low-Altitude Dryden Lateral Turbulence Filter
        V_eff = max(p.v, 2.0);
        tau_d = L_v / V_eff;
        K_d   = sigma_v * sqrt(tau_d / pi);
        w_n   = randn() / sqrt(dt);

        % State-space realization of H_v(s) = K_d * (1 + sqrt(3)*tau_d*s) / (1 + tau_d*s)^2
        dx_d1 = x_d2;
        dx_d2 = (w_n - 2 * tau_d * x_d2 - x_d1) / (tau_d^2);
        x_d1  = x_d1 + dx_d1 * dt;
        x_d2  = x_d2 + dx_d2 * dt;
        v_turb = K_d * (x_d1 + sqrt(3) * tau_d * x_d2);

        vw = v_wind_mean + v_turb;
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

        % Physical Servo constraints
        err = u_cmd - delta(k);
        if abs(err) < ctrl.deadband
            delta_dot = 0;
        else
            delta_dot = err / ctrl.tau;
        end
        delta_dot = max(-ctrl.max_slew, min(ctrl.max_slew, delta_dot));
        delta(k+1) = max(-ctrl.max_def, min(ctrl.max_def, delta(k) + delta_dot * dt));

        % Nonlinear Rigid-Body Dynamics
        tau_TVC  = p.T * p.l_TVC * sin(delta(k));
        tau_aero = -q_dyn * ctrl.S_ref * ctrl.C_Na * p.SM * sin(alpha_eff);
        tau_damp = -q_dyn * ctrl.S_ref * ctrl.D * ctrl.C_mq * (ctrl.D / (2 * max(v_air, 1))) * theta_dot(k);
        theta_ddot = (tau_TVC + tau_aero + tau_damp) / p.I;

        theta_dot(k+1) = theta_dot(k) + theta_ddot * dt;
        theta(k+1)     = theta(k) + theta_dot(k+1) * dt;
    end

    theta_all(:, r) = rad2deg(theta);
    delta_all(:, r) = rad2deg(delta);
    cmd_all(:, r)   = rad2deg(u_cmd_log);
    slew_all(:, r)  = [0; diff(rad2deg(delta)) ./ dt];
    vw_all(:, r)    = vw_log;
end

% Summary & Plots
max_theta_mc = max(abs(theta_all(:)));
max_delta_mc = max(abs(delta_all(:)));
max_slew_mc  = max(abs(slew_all(:)));
rms_slew_mc  = mean(sqrt(mean(slew_all.^2, 1)));

fprintf('--- Dryden Monte Carlo Summary (%d runs, tau=%.3fs, sigma_v=%.1f m/s) ---\n', ...
    n_runs, ctrl.tau, sigma_v);
fprintf('Peak |theta|    : %.2f deg\n', max_theta_mc);
fprintf('Peak |delta|    : %.2f deg (limit: +/- %.1f deg)\n', max_delta_mc, rad2deg(ctrl.max_def));
fprintf('Peak |slew|     : %.1f deg/s (limit: %.0f deg/s)\n', max_slew_mc, rad2deg(ctrl.max_slew));
fprintf('Avg RMS slew    : %.1f deg/s (thermal/current indicator)\n', rms_slew_mc);

figure('Name', 'Dryden Turbulence Monte Carlo Replay', 'Position', [100, 100, 1050, 820]);

subplot(4, 1, 1);
plot(t, theta_all, 'Color', [0.3, 0.7, 1.0, 0.35], 'LineWidth', 1.0); hold on;
plot(t, theta_all(:, 1), 'w', 'LineWidth', 1.6); grid on;
yline(0, 'r--', 'Target 0°');
ylabel('Attitude \theta [deg]');
title(sprintf('Dryden Turbulence Replay (%d Seeds, \\sigma_v = %.1f m/s, \\tau = %.3f s, \\theta_{max} = %.0f°)', ...
    n_runs, sigma_v, ctrl.tau, rad2deg(ctrl.theta_max)));

subplot(4, 1, 2);
plot(t, delta_all, 'Color', [0.3, 0.7, 1.0, 0.35], 'LineWidth', 1.0); hold on;
plot(t, delta_all(:, 1), 'w', 'LineWidth', 1.6); grid on;
yline(rad2deg(ctrl.max_def), 'r--'); yline(-rad2deg(ctrl.max_def), 'r--');
ylabel('Gimbal \delta [deg]');

subplot(4, 1, 3);
plot(t, slew_all, 'Color', [0.3, 0.7, 1.0, 0.35], 'LineWidth', 1.0); hold on;
plot(t, slew_all(:, 1), 'w', 'LineWidth', 1.6); grid on;
yline(rad2deg(ctrl.max_slew), 'r--', '300 deg/s Limit'); yline(-rad2deg(ctrl.max_slew), 'r--');
ylabel('Slew Rate [deg/s]');

subplot(4, 1, 4);
plot(t, vw_all, 'Color', [1.0, 0.55, 0.2, 0.35], 'LineWidth', 1.0); hold on;
plot(t, vw_all(:, 1), 'Color', [1.0, 0.65, 0.1], 'LineWidth', 1.6); grid on;
ylabel('Crosswind [m/s]');
xlabel('Time [s]');
ctrl_nom = LQR_Obj('NonLinear_sim_val.csv', 0.04); ctrl_nom.exportCpp();