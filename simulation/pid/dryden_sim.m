clear; clc; close all;


filename = 'NonLinear_sim_val.csv';
raw = readmatrix(filename, 'CommentStyle', '#');

% Column mapping:
t_all   = raw(:, 1);
v_all   = raw(:, 2);
mass_kg = raw(:, 4) / 1000;
I_yy    = raw(:, 5);
x_CP_m  = raw(:, 7) / 100;
x_CG_m  = raw(:, 8) / 100;
T_N     = raw(:, 9);

burn_idx = find(T_N > 0);
t_csv    = t_all(burn_idx);
v_csv    = v_all(burn_idx);
I_b      = I_yy(burn_idx);
CP_b     = x_CP_m(burn_idx);
CG_b     = x_CG_m(burn_idx);
T_b      = T_N(burn_idx);

% Fill initial NaN values in CP
first_valid_CP = find(~isnan(CP_b), 1, 'first');
CP_b(1:first_valid_CP-1) = CP_b(first_valid_CP);

t_start = t_csv(1);
t_end   = t_csv(end);

% Mechanical Specs
D        = 0.102;
S_ref    = pi * (D/2)^2;
rho      = 1.225;
x_gimbal = 0.930;

C_Na     = 8.93;
C_mq     = 0.011;

tau      = 0.055;
max_def  = deg2rad(5);
max_slew = deg2rad(300);
deadband = deg2rad(0.12);

% LQR Table
theta_max     = deg2rad(2);
theta_dot_max = deg2rad(30);
delta_max     = deg2rad(5);
u_max         = deg2rad(5);

Q = diag([1/theta_max^2, 1/theta_dot_max^2, 1/delta_max^2]);
R = 1/u_max^2;

v_bp = [0, 25, 50, 72.8];
K_table = zeros(length(v_bp), 3);

[~, peak_idx] = max(T_b);
I_nom  = I_b(peak_idx);
SM_nom = CP_b(peak_idx) - CG_b(peak_idx);
l_nom  = x_gimbal - CG_b(peak_idx);
T_nom  = T_b(peak_idx);

for i = 1:length(v_bp)
    q = 0.5 * rho * v_bp(i)^2;
    M_alpha = -(q * S_ref * C_Na * SM_nom) / I_nom;
    M_q     = -(q * C_mq) / I_nom;
    M_delta =  (T_nom * l_nom) / I_nom;

    A = [0, 1, 0; M_alpha, M_q, M_delta; 0, 0, -1/tau];
    B = [0; 0; 1/tau];
    K_table(i, :) = lqr(A, B, Q, R);
end

% Dryden Turbulence Settings
sigma_v     = 2.0;
L_v         = 30.0;
v_wind_mean = 0.0;
n_runs      = 20;


%ICM Specific values
gyro_noise_std = deg2rad(0.045); 
gyro_bias      = deg2rad(0.5); 

dt = 0.002;
t  = (t_start:dt:t_end)';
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

        vk  = interp1(t_csv, v_csv, tk, 'linear', 'extrap');
        Tk  = interp1(t_csv, T_b,   tk, 'linear', 'extrap');
        Ik  = interp1(t_csv, I_b,   tk, 'linear', 'extrap');
        CGk = interp1(t_csv, CG_b,  tk, 'linear', 'extrap');
        CPk = interp1(t_csv, CP_b,  tk, 'linear', 'extrap');
        SMk = CPk - CGk;
        lk  = x_gimbal - CGk;

        % Low-Altitude Dryden Lateral Turbulence Filter
        V_eff = max(vk, 2.0);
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

        v_air = hypot(vk, vw);
        q_dyn = 0.5 * rho * v_air^2;

        if vk > 1.0
            alpha_eff = theta(k) + atan2(vw, vk);
        else
            alpha_eff = theta(k);
        end

        % simulated LQR
        v_clamped = min(max(v_air, v_bp(1)), v_bp(end));
        K_now = [interp1(v_bp, K_table(:,1), v_clamped), ...
                 interp1(v_bp, K_table(:,2), v_clamped), ...
                 interp1(v_bp, K_table(:,3), v_clamped)];

        theta_dot_meas = theta_dot(k) + gyro_bias + gyro_noise_std * randn();
        u_raw = -(K_now(1) * theta(k) + K_now(2) * theta_dot_meas + K_now(3) * delta_est(k));
        u_cmd = max(-max_def, min(max_def, u_raw));
        u_cmd_log(k) = u_cmd;

        delta_est(k+1) = delta_est(k) + (dt / tau) * (u_cmd - delta_est(k));

        % Physical Servo constraints
        err = u_cmd - delta(k);
        if abs(err) < deadband
            delta_dot = 0;
        else
            delta_dot = err / tau;
        end
        delta_dot = max(-max_slew, min(max_slew, delta_dot));
        delta(k+1) = max(-max_def, min(max_def, delta(k) + delta_dot * dt));

        % Nonlinear Rigid-Body Dynamics
        tau_TVC  = Tk * lk * sin(delta(k));
        tau_aero = -q_dyn * S_ref * C_Na * SMk * sin(alpha_eff);
        tau_damp = -q_dyn * C_mq * theta_dot(k);
        theta_ddot = (tau_TVC + tau_aero + tau_damp) / Ik;

        theta_dot(k+1) = theta_dot(k) + theta_ddot * dt;
        theta(k+1)     = theta(k) + theta_dot(k+1) * dt;
    end

    theta_all(:, r) = rad2deg(theta);
    delta_all(:, r) = rad2deg(delta);
    cmd_all(:, r)   = rad2deg(u_cmd_log);
    slew_all(:, r)  = [0; diff(rad2deg(delta)) ./ dt];
    vw_all(:, r)    = vw_log;
end

% Plots
max_theta_mc = max(abs(theta_all(:)));
max_delta_mc = max(abs(delta_all(:)));
max_slew_mc  = max(abs(slew_all(:)));
rms_slew_mc  = mean(sqrt(mean(slew_all.^2, 1)));

fprintf('--- Dryden Monte Carlo Summary (%d runs, tau=%.3fs, sigma_v=%.1f m/s) ---\n', n_runs, tau, sigma_v);
fprintf('Peak |theta|    : %.2f deg\n', max_theta_mc);
fprintf('Peak |delta|    : %.2f deg (limit: +/- 5.0 deg)\n', max_delta_mc);
fprintf('Peak |slew|     : %.1f deg/s (limit: 300 deg/s)\n', max_slew_mc);
fprintf('Avg RMS slew    : %.1f deg/s (thermal/current indicator)\n', rms_slew_mc);

figure('Name', 'Dryden Turbulence Monte Carlo Replay', 'Position', [100, 100, 1050, 820]);

subplot(4, 1, 1);
plot(t, theta_all, 'Color', [0.3, 0.7, 1.0, 0.35], 'LineWidth', 1.0); hold on;
plot(t, theta_all(:, 1), 'w', 'LineWidth', 1.6); grid on;
yline(0, 'r--', 'Target 0°');
ylabel('Attitude \theta [deg]');
title(sprintf('Dryden Turbulence Replay (%d Seeds, \\sigma_v = %.1f m/s, \\tau = %.3f s, \\theta_{max} = 2°)', ...
    n_runs, sigma_v, tau));

subplot(4, 1, 2);
plot(t, delta_all, 'Color', [0.3, 0.7, 1.0, 0.35], 'LineWidth', 1.0); hold on;
plot(t, delta_all(:, 1), 'w', 'LineWidth', 1.6); grid on;
yline(5, 'r--'); yline(-5, 'r--');
ylabel('Gimbal \delta [deg]');

subplot(4, 1, 3);
plot(t, slew_all, 'Color', [0.3, 0.7, 1.0, 0.35], 'LineWidth', 1.0); hold on;
plot(t, slew_all(:, 1), 'w', 'LineWidth', 1.6); grid on;
yline(300, 'r--', '300 deg/s Limit'); yline(-300, 'r--');
ylabel('Slew Rate [deg/s]');

subplot(4, 1, 4);
plot(t, vw_all, 'Color', [1.0, 0.55, 0.2, 0.35], 'LineWidth', 1.0); hold on;
plot(t, vw_all(:, 1), 'Color', [1.0, 0.65, 0.1], 'LineWidth', 1.6); grid on;
ylabel('Crosswind [m/s]');
xlabel('Time [s]');
