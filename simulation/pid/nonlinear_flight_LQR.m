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
m_b      = mass_kg(burn_idx);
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

x_gimbal = 0.935;

C_Na     = 8.93;
C_mq     = 0.011;

tau      = 0.055; %0.04 unloaded tests, is useful for tuning, 0.055 benchmark for loaded
max_def  = deg2rad(5);
max_slew = deg2rad(300);
deadband = deg2rad(0.12);

%LQR Table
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

% Configurable Wind Gust Schedule & Sensor Noise
gust_events = [0.45, 0.75,  6.0;
               1.15, 1.45, -6.0];

rng(42);
%ICM Specific values
gyro_noise_std = deg2rad(0.045); 
gyro_bias      = deg2rad(0.5); 


dt = 0.002;
t  = (t_start:dt:t_end)';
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

    vk  = interp1(t_csv, v_csv, tk, 'linear', 'extrap');
    Tk  = interp1(t_csv, T_b,   tk, 'linear', 'extrap');
    Ik  = interp1(t_csv, I_b,   tk, 'linear', 'extrap');
    CGk = interp1(t_csv, CG_b,  tk, 'linear', 'extrap');
    CPk = interp1(t_csv, CP_b,  tk, 'linear', 'extrap');
    SMk = CPk - CGk;
    lk  = x_gimbal - CGk;
    v_log(k) = vk;

    vw = 0;
    for g_idx = 1:size(gust_events, 1)
        if tk >= gust_events(g_idx, 1) && tk <= gust_events(g_idx, 2)
            vw = gust_events(g_idx, 3);
        end
    end
    vw_log(k) = vw;

    v_air = hypot(vk, vw);
    q_dyn = 0.5 * rho * v_air^2;

    if vk > 1.0
        alpha_eff = theta(k) + atan2(vw, vk);
    else
        alpha_eff = theta(k);
    end

    %Simulated LQR
    v_clamped = min(max(v_air, v_bp(1)), v_bp(end));
    K_now = [interp1(v_bp, K_table(:,1), v_clamped), ...
             interp1(v_bp, K_table(:,2), v_clamped), ...
             interp1(v_bp, K_table(:,3), v_clamped)];

    theta_dot_meas = theta_dot(k) + gyro_bias + gyro_noise_std * randn();

    u_raw = -(K_now(1) * theta(k) + K_now(2) * theta_dot_meas + K_now(3) * delta_est(k));
    u_cmd = max(-max_def, min(max_def, u_raw));
    u_cmd_log(k) = u_cmd;

    delta_est(k+1) = delta_est(k) + (dt / tau) * (u_cmd - delta_est(k));

    % physical servo + gimbal clamps
    err = u_cmd - delta(k);
    if abs(err) < deadband
        delta_dot = 0;
    else
        delta_dot = err / tau;
    end
    delta_dot = max(-max_slew, min(max_slew, delta_dot));
    delta(k+1) = max(-max_def, min(max_def, delta(k) + delta_dot * dt));

    %Nonlinear Rigid-Body Rotational Dynamics
    tau_TVC  = Tk * lk * sin(delta(k));
    tau_aero = -q_dyn * S_ref * C_Na * SMk * sin(alpha_eff);
    tau_damp = -q_dyn * C_mq * theta_dot(k);

    theta_ddot = (tau_TVC + tau_aero + tau_damp) / Ik;

    theta_dot(k+1) = theta_dot(k) + theta_ddot * dt;
    theta(k+1)     = theta(k) + theta_dot(k+1) * dt;
end
v_log(end) = v_csv(end);

% plots
figure('Name', 'Nonlinear TVC Boost Replay (Gust Schedule)', 'Position', [100, 100, 1050, 800]);

subplot(4, 1, 1);
plot(t, rad2deg(theta), 'LineWidth', 1.6); hold on; grid on;
yline(0, 'k--', 'Target (0°)', 'HandleVisibility', 'off');
ylabel('Attitude \theta [deg]');
title('Nonlinear Boost Replay: Configurable Wind Gusts + Recovery (\theta_{max} = 4°)');

subplot(4, 1, 2);
plot(t, rad2deg(delta), 'LineWidth', 1.6, 'DisplayName', 'True Gimbal'); hold on; grid on;
plot(t, rad2deg(u_cmd_log), '--', 'LineWidth', 1.0, 'DisplayName', 'Clamped Cmd');
yline(rad2deg(max_def), 'r--', 'HandleVisibility', 'off');
yline(-rad2deg(max_def), 'r--', 'HandleVisibility', 'off');
ylabel('Gimbal \delta [deg]');
legend('Location', 'best');

subplot(4, 1, 3);
slew_dps = [0; diff(rad2deg(delta)) ./ dt];
plot(t, slew_dps, 'LineWidth', 1.3); hold on; grid on;
yline(rad2deg(max_slew), 'r--', '300 deg/s Rated Limit');
yline(-rad2deg(max_slew), 'r--', 'HandleVisibility', 'off');
ylabel('Slew Rate [deg/s]');

subplot(4, 1, 4);
plot(t, vw_log, 'LineWidth', 1.6, 'Color', [0.85, 0.33, 0.1]); grid on;
ylim([-8, 8]);
ylabel('Crosswind [m/s]');
xlabel('Time [s]');
