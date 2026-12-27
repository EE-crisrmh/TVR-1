clear; clc; close all;
rng(101);

lqr_dir = 'C:\Users\fizzi\OneDrive\Desktop\proxima\TVR-1\simulation\Gimbal_Control\lqr';
addpath(lqr_dir);

ctrl = LQR_Obj(fullfile(lqr_dir, 'NonLinear_sim_val.csv'), 0.055);
ctrl.x_gimbal      = 0.930;
ctrl.theta_max     = deg2rad(3);
ctrl.theta_dot_max = deg2rad(15);
ctrl = ctrl.computeGainTable();

eskf = ESKF_Obj(0.02, deg2rad(0.05));
eskf.sigma_ba  = 1e-4;
eskf.sigma_bg  = 1e-5;
eskf.R_acc     = (0.08)^2 * eye(3);
eskf.R_baro    = (1.0)^2;
eskf.gate_baro = 9.0;

dt        = 0.002;                    
t_pad     = 5.0;                      
t_burn    = ctrl.t_end - ctrl.t_start;
t_end     = t_pad + t_burn;
t         = (0:dt:t_end)';
N         = length(t);
baro_step = 10;                       

g_ned = [0; 0; 9.80665];

% True hardware biases (post-calibration residual accel bias + uncalibrated gyro bias)
ba_true = [0.015; -0.010; 0.020];
bg_true = deg2rad([0.4; -0.5; 0.3]); 

sigma_a_sim    = 0.015;
sigma_g_sim    = deg2rad(0.045);      
sigma_baro_sim = 0.8;


sigma_v     = 2.0;                   
L_v         = 30.0;                   
v_wind_mean = 0.0;
x_d1 = 0; x_d2 = 0;


theta = deg2rad(2.5);
q_true = [cos(theta/2); 0; sin(theta/2); 0];
theta_dot = 0;
delta     = 0;
delta_est = 0;
p_true    = [0; 0; 0];
v_true    = [0; 0; 0];


theta_true_log = zeros(N, 1);
theta_est_log  = zeros(N, 1);
pitch_err_log  = zeros(N, 1);
pitch_3sig_log = zeros(N, 1);
bg_y_log       = zeros(N, 1);
delta_true_log = zeros(N, 1);
delta_cmd_log  = zeros(N, 1);
vw_log         = zeros(N, 1);
speed_true_log = zeros(N, 1);
speed_est_log  = zeros(N, 1);


liftoff_applied = false;

for k = 2:N
    tk = t(k-1);
    in_flight = (tk >= t_pad);

   
    if ~in_flight
        
        a_net_ned = [0; 0; 0];
        w_true_b  = [0; 0; 0];
        u_cmd     = 0;
        vw        = 0;
    else
       
        if ~liftoff_applied
            theta = deg2rad(2.5);
            q_true = [cos(theta/2); 0; sin(theta/2); 0];
            liftoff_applied = true;
        end

        
        t_burn_k = min(ctrl.t_start + (tk - t_pad), ctrl.t_end);
        p = ctrl.getPlantAt(t_burn_k);

      
        V_eff = max(p.v, 2.0);
        tau_d = L_v / V_eff;
        K_d   = sigma_v * sqrt(tau_d / pi);
        w_n   = randn() / sqrt(dt);
        dx_d1 = x_d2;
        dx_d2 = (w_n - 2 * tau_d * x_d2 - x_d1) / (tau_d^2);
        x_d1  = x_d1 + dx_d1 * dt;
        x_d2  = x_d2 + dx_d2 * dt;
        vw    = v_wind_mean + K_d * (x_d1 + sqrt(3) * tau_d * x_d2);

        v_air = hypot(p.v, vw);
        q_dyn = 0.5 * ctrl.rho * v_air^2;
        alpha_eff = theta + (p.v > 1.0) * atan2(vw, p.v);

       
        err = u_cmd_prev - delta;
        if abs(err) < ctrl.deadband
            delta_dot = 0;
        else
            delta_dot = err / ctrl.tau;
        end
        delta_dot = max(-ctrl.max_slew, min(ctrl.max_slew, delta_dot));
        delta     = max(-ctrl.max_def, min(ctrl.max_def, delta + delta_dot * dt));

       
        tau_TVC    = p.T * p.l_TVC * sin(delta);
        tau_aero   = -q_dyn * ctrl.S_ref * ctrl.C_Na * p.SM * sin(alpha_eff);
        tau_damp   = -q_dyn * ctrl.S_ref * ctrl.D * ctrl.C_mq * (ctrl.D / (2 * max(v_air, 1))) * theta_dot;
        theta_ddot = (tau_TVC + tau_aero + tau_damp) / p.I;

        theta_dot = theta_dot + theta_ddot * dt;
        theta     = theta + theta_dot * dt;

        
        a_up      = p.T / max(p.m, 0.1);
        if ~isfield(p, 'm'), a_up = 50; end
        a_net_ned = [a_up * sin(theta); 0; -a_up * cos(theta)];
        w_true_b  = [0; theta_dot; 0];
    end

    
    R_tb   = ESKF_Obj.quat2rotm_ned(q_true);
    a_true_b = R_tb' * (a_net_ned - g_ned);
    v_true = v_true + a_net_ned * dt;
    p_true = p_true + v_true * dt + 0.5 * a_net_ned * dt^2;
    q_true = ESKF_Obj.quat_norm(ESKF_Obj.quat_mul(q_true, [1; 0.5 * w_true_b * dt]));

  
    a_m = a_true_b + ba_true + sigma_a_sim * randn(3, 1);
    w_m = w_true_b + bg_true + sigma_g_sim * randn(3, 1);

    eskf.predict(a_m, w_m, dt);

    if ~in_flight
        eskf.updateGravity(a_m);
    end
    if mod(k, baro_step) == 0
        h_meas = -p_true(3) + sigma_baro_sim * randn();
        eskf.updateBaro(h_meas);
    end

    [~, pitch_est, ~] = eskf.getEuler();
    w_corr            = eskf.getCorrectedRate(w_m);
    v_est             = eskf.getSpeed();

    if in_flight
        [u_cmd, delta_est] = ctrl.stepController(v_est, pitch_est, w_corr(2), delta_est, dt);
    else
        u_cmd = 0;
        delta_est = 0;
    end
    u_cmd_prev = u_cmd;

    sig3 = eskf.getAtt3SigmaDeg();
    theta_true_log(k) = rad2deg(theta);
    theta_est_log(k)  = rad2deg(pitch_est);
    pitch_err_log(k)  = rad2deg(pitch_est - theta);
    pitch_3sig_log(k) = sig3(2);
    bg_y_log(k)       = rad2deg(eskf.bg(2));
    delta_true_log(k) = rad2deg(delta);
    delta_cmd_log(k)  = rad2deg(u_cmd);
    vw_log(k)         = vw;
    speed_true_log(k) = norm(v_true);
    speed_est_log(k)  = v_est;
end

%Plot and Logs
figure('Name', 'Closed-Loop ESKF -> LQR + Dryden Wind', 'Position', [80, 50, 1100, 860]);

subplot(4, 1, 1);
plot(t, theta_true_log, 'k', 'LineWidth', 1.5, 'DisplayName', 'True \theta', 'Color', 'White'); hold on; grid on;
plot(t, theta_est_log, 'b--', 'LineWidth', 1.2, 'DisplayName', 'ESKF \theta');
xline(t_pad, 'r:', 'Liftoff');
xlim([t_pad - 0.2, t_end]);
ylabel('Pitch [deg]'); legend('Location', 'best');
title('Closed-Loop Flight: ESKF\_Obj \rightarrow LQR\_Obj under Dryden Turbulence (\sigma_v = 2.0 m/s)');

subplot(4, 1, 2);
plot(t, pitch_err_log, 'LineWidth', 1.2, 'DisplayName', 'Pitch Error'); hold on; grid on;
plot(t,  pitch_3sig_log, 'r--', 'DisplayName', '\pm 3\sigma Bound');
plot(t, -pitch_3sig_log, 'r--', 'HandleVisibility', 'off');
xlim([t_pad - 0.2, t_end]);
ylabel('ESKF Err [deg]'); legend('Location', 'best');

subplot(4, 1, 3);
plot(t, delta_true_log, 'LineWidth', 1.4, 'DisplayName', 'True Gimbal \delta'); hold on; grid on;
plot(t, delta_cmd_log, '--', 'LineWidth', 1.0, 'DisplayName', 'LQR Cmd');
yline(rad2deg(ctrl.max_def), 'r--'); yline(-rad2deg(ctrl.max_def), 'r--');
xlim([t_pad - 0.2, t_end]);
ylabel('Gimbal [deg]'); legend('Location', 'best');

subplot(4, 1, 4);
plot(t, vw_log, 'Color', [1.0, 0.55, 0.1], 'LineWidth', 1.3); grid on;
xlim([t_pad - 0.2, t_end]);
ylabel('Crosswind [m/s]'); xlabel('Time [s]');
