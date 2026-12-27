clear; clc; close all;
rng(42);

dt_imu   = 0.002;             
t_pad    = 5.0; 
t_burn   = 2.4;
t_coast  = 6.6;
t_end    = t_pad + t_burn + t_coast;
t        = (0:dt_imu:t_end)';
N        = length(t);

rate_baro = 50;                
baro_step = round(1 / (rate_baro * dt_imu));

g_ned = [0; 0; 9.80665];       

ba_true = [0.08; -0.05; 0.12];             
bg_true = deg2rad([0.4; -0.5; 0.3]);      

sigma_a_sim    = 0.015;                   
sigma_g_sim    = deg2rad(0.045);           
sigma_baro_sim = 0.8;                      

p_true = zeros(3, N);
v_true = zeros(3, N);
q_true = repmat([1; 0; 0; 0], 1, N);      
a_true_body = zeros(3, N);
w_true_body = zeros(3, N);


for k = 1:N-1
    tk = t(k);
    if tk < t_pad
        a_net_ned = [0; 0; 0];
        w_b       = [0; 0; 0];
    elseif tk < t_pad + t_burn
        tb = tk - t_pad;
        a_up = 58 * sin(pi * min(tb / t_burn, 1))^0.5;
        a_net_ned = [0; 0; -a_up];
        w_b = [0; deg2rad(2.5) * cos(2 * pi * 0.7 * tb); deg2rad(0.8) * sin(2 * pi * 0.4 * tb)];
    else
        drag = 0.002 * norm(v_true(:, k)) * v_true(:, k);
        a_net_ned = g_ned - drag;
        w_b = [0; deg2rad(0.5) * exp(-(tk - t_pad - t_burn)); 0];
    end

    R_tb = ESKF_Obj.quat2rotm_ned(q_true(:, k));
    a_true_body(:, k) = R_tb' * (a_net_ned - g_ned); 
    w_true_body(:, k) = w_b;

    v_true(:, k+1) = v_true(:, k) + a_net_ned * dt_imu;
    p_true(:, k+1) = p_true(:, k) + v_true(:, k) * dt_imu + 0.5 * a_net_ned * dt_imu^2;
    q_true(:, k+1) = ESKF_Obj.quat_norm(ESKF_Obj.quat_mul(q_true(:, k), [1; 0.5 * w_b * dt_imu]));
end
a_true_body(:, end) = a_true_body(:, end-1);
w_true_body(:, end) = w_true_body(:, end-1);

eskf = ESKF_Obj(0.02, deg2rad(0.05));     
eskf.sigma_ba  = 1e-4;
eskf.sigma_bg  = 1e-5;
eskf.R_baro    = (1.0)^2;                 
eskf.R_acc     = (0.08)^2 * eye(3);
eskf.gate_baro = 9.0;

p_est   = zeros(3, N);
v_est   = zeros(3, N);
q_est   = repmat([1; 0; 0; 0], 1, N);
ba_est  = zeros(3, N);
bg_est  = zeros(3, N);
att_3sig = zeros(3, N);
att_3sig(:, 1) = eskf.getAtt3SigmaDeg();

% ESKF Loop 
for k = 2:N
    a_m = a_true_body(:, k-1) + ba_true + sigma_a_sim * randn(3, 1);
    w_m = w_true_body(:, k-1) + bg_true + sigma_g_sim * randn(3, 1);

    eskf.predict(a_m, w_m, dt_imu);

    in_flight = (t(k) >= t_pad);
    if ~in_flight
        eskf.updateGravity(a_m);
    end

    if mod(k, baro_step) == 0
        h_meas = -p_true(3, k) + sigma_baro_sim * randn();
        eskf.updateBaro(h_meas);
    end

   
    p_est(:, k)    = eskf.p;
    v_est(:, k)    = eskf.v;
    q_est(:, k)    = eskf.q;
    ba_est(:, k)   = eskf.ba;
    bg_est(:, k)   = eskf.bg;
    att_3sig(:, k) = eskf.getAtt3SigmaDeg();
end


att_err_deg = zeros(3, N);
for k = 1:N
    q_true_conj = [q_true(1, k); -q_true(2:4, k)];
    dq = ESKF_Obj.quat_mul(q_true_conj, q_est(:, k));
    if dq(1) < 0, dq = -dq; end
    att_err_deg(:, k) = rad2deg(2 * dq(2:4));
end

%Plots and Logs
fprintf('--- ESKF_Obj Tuning Summary (No GNSS, Post-Burnout) ---\n');
fprintf('Final Alt Error   : %.2f m\n',  (-p_est(3,end)) - (-p_true(3,end)));
fprintf('Final Vel Error   : %.2f m/s\n', v_est(3,end) - v_true(3,end));
fprintf('Peak Att Error    : %.2f deg (Pitch)\n', max(abs(att_err_deg(2, t >= t_pad))));
fprintf('Final ba_x Error  : %.3f m/s^2 (True: %.3f, Est: %.3f)\n', ...
    ba_est(1,end) - ba_true(1), ba_true(1), ba_est(1,end));
fprintf('Final bg_y Error  : %.3f deg/s (True: %.3f, Est: %.3f)\n', ...
    rad2deg(bg_est(2,end) - bg_true(2)), rad2deg(bg_true(2)), rad2deg(bg_est(2,end)));

figure('Name', '15-State ESKF_Obj Tuning Diagnostics (No GNSS)', 'Position', [80, 60, 1100, 820]);

subplot(4, 1, 1);
plot(t, att_err_deg(2, :), 'LineWidth', 1.4, 'DisplayName', 'Pitch Error'); hold on; grid on;
plot(t,  att_3sig(2, :), 'r--', 'DisplayName', '\pm 3\sigma Bound');
plot(t, -att_3sig(2, :), 'r--', 'HandleVisibility', 'off');
xline(t_pad, 'k:', 'Liftoff'); xline(t_pad + t_burn, 'k:', 'Burnout');
ylim([-2, 2]);
ylabel('Pitch Err [deg]'); legend('Location', 'best');
title('ESKF\_Obj Pitch Error vs. 3\sigma Covariance Bounds (IMU + Baro + Accel Bias in H_{acc})');

subplot(4, 1, 2);
plot(t, -p_true(3, :), 'k', 'LineWidth', 1.4, 'DisplayName', 'True Alt'); hold on; grid on;
plot(t, -p_est(3, :), 'b--', 'LineWidth', 1.2, 'DisplayName', 'ESKF Alt');
xline(t_pad, 'k:', 'HandleVisibility', 'off');
ylabel('Altitude [m]'); legend('Location', 'best');

subplot(4, 1, 3);
plot(t, vecnorm(v_true), 'k', 'LineWidth', 1.4, 'DisplayName', 'True Speed'); hold on; grid on;
plot(t, vecnorm(v_est), 'b--', 'LineWidth', 1.2, 'DisplayName', 'ESKF Speed');
ylabel('Speed ||v|| [m/s]'); legend('Location', 'best');

subplot(4, 1, 4);
plot(t, rad2deg(bg_est(2, :)), 'b', 'LineWidth', 1.4, 'DisplayName', 'Est bg_y'); hold on; grid on;
yline(rad2deg(bg_true(2)), 'r--', 'True bg_y');
xline(t_pad, 'k:', 'Liftoff');
ylabel('Gyro Bias [deg/s]'); xlabel('Time [s]'); legend('Location', 'best');
