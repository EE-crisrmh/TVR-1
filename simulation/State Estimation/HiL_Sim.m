
clear; clc; close all;

lqr_dir = 'C:\Users\fizzi\OneDrive\Desktop\proxima\TVR-1\simulation\Gimbal_Control\lqr';
addpath(lqr_dir);

eskf = ESKF_Obj(0.045, deg2rad(0.065));          
ctrl = LQR_Obj('C:\Users\fizzi\OneDrive\Desktop\proxima\TVR-1\simulation\Gimbal_Control\lqr\Nonlinear_sim_val_H123W8.csv', 0.055);  
ctrl.x_gimbal      = 0.930;
ctrl.theta_max     = deg2rad(3);
ctrl.theta_dot_max = deg2rad(15);
ctrl = ctrl.computeGainTable();

T = readtable('mpu6050_static_100Hz_10min-sample.csv');
t = (T.t_us - T.t_us(1)) * 1e-6;
N = length(t);

g_mag      = 9.80665;
a_meas_all = -[T.ax_g, T.ay_g, T.az_g]' * g_mag;          % Flip to NED (+Z down)
w_meas_all = deg2rad([T.gx_dps, T.gy_dps, T.gz_dps])';    


pitch_log   = zeros(N, 1);
pitch3_log  = zeros(N, 1);
bg_y_log    = zeros(N, 1);
delta_cmd   = zeros(N, 1);
delta_est   = 0;
baro_step   = 2;   % 50 Hz baro hold @ 100 Hz IMU

for k = 2:N
    dt  = max(t(k) - t(k-1), 1e-5);
    a_m = a_meas_all(:, k-1);
    w_m = w_meas_all(:, k-1);

    % Noise to see reponse of system, will likely make a more robust
    % simulation for this later
    if t(k) >= 250.0 && t(k) <= 250.5
        w_m(2) = w_m(2) + deg2rad(15);
    end
    % ESKF State Estimation
    eskf.predict(a_m, w_m, dt);
    eskf.updateGravity(a_m);
    if mod(k, baro_step) == 0
        eskf.updateBaro(0.0);
    end

    [~, pitch_est, ~] = eskf.getEuler();
    w_corr            = eskf.getCorrectedRate(w_m);
    v_est             = eskf.getSpeed();

    % LQR Loop
    [u_cmd, delta_est] = ctrl.stepController(v_est, pitch_est, w_corr(2), delta_est, dt);

    % Log
    sig3          = eskf.getAtt3SigmaDeg();
    pitch_log(k)  = rad2deg(pitch_est);
    pitch3_log(k) = sig3(2);
    bg_y_log(k)   = rad2deg(eskf.bg(2));
    delta_cmd(k)  = rad2deg(u_cmd);
end

%% Plot End-to-End Outputs
figure('Name', 'End-to-End ESKF -> LQR HIL Replay', 'Position', [80, 60, 1050, 720]);

subplot(3, 1, 1);
plot(t, pitch_log, 'LineWidth', 1.2, 'DisplayName', 'ESKF Pitch'); hold on; grid on;
plot(t,  pitch3_log, 'r--', 'DisplayName', '\pm 3\sigma Bound');
plot(t, -pitch3_log, 'r--', 'HandleVisibility', 'off');
ylabel('Pitch [deg]'); legend('Location', 'best');
title('End-to-End ESKF \rightarrow LQR on Static 100 Hz MPU-6050 Data');
xlim([248, 254])

subplot(3, 1, 2);
plot(t, bg_y_log, 'b', 'LineWidth', 1.2, 'DisplayName', 'Est bg_y'); hold on; grid on;
yline(rad2deg(mean(w_meas_all(2, :))), 'r--', 'CSV Mean bg_y');
ylabel('Gyro Bias [deg/s]'); legend('Location', 'best');
xlim([248, 254])

subplot(3, 1, 3);
plot(t, delta_cmd, 'Color', [0.2, 0.8, 0.4], 'LineWidth', 1.2); grid on;
yline(rad2deg(ctrl.max_def), 'r--'); yline(-rad2deg(ctrl.max_def), 'r--');
ylabel('LQR Cmd \delta [deg]'); xlabel('Time [s]');
title('Gimbal Command Driven by Live ESKF Output (Static Pad)');
xlim([248, 254])