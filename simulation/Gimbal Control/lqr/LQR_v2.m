%% TVC Augmented LQR Step Response & C++ Export (Using TVC_LQR Object)
clear; clc; close all;

% Instantiate controller object (CSV filename, loaded tau [s])
ctrl = LQR_Obj('NonLinear_sim_val_H123W8.csv', 0.055);

n_bp = length(ctrl.v_bp);
figure('Name', 'Closed-Loop Step Response (5 deg Command)', 'Position', [100, 100, 1000, 600]);

t = 0:0.002:1.5;
theta_cmd = deg2rad(5) * ones(size(t));

for i = 1:n_bp
    v = ctrl.v_bp(i);
    q = 0.5 * ctrl.rho * v^2;

    M_alpha = -(q * ctrl.S_ref * ctrl.C_Na * ctrl.SM_nom) / ctrl.I_nom;
    M_q     = -(q * ctrl.S_ref * ctrl.D * ctrl.C_mq * (ctrl.D / (2 * max(v, 1)))) / ctrl.I_nom;
    M_delta =  (ctrl.T_nom * ctrl.l_nom) / ctrl.I_nom;

    A = [0,       1,    0;
         M_alpha, M_q,  M_delta;
         0,       0,   -1/ctrl.tau];
    B = [0; 0; 1/ctrl.tau];
    C = [1, 0, 0];

    K = ctrl.K_table(i, :);

    sys_cl    = ss(A - B*K, B, C, 0);
    N_bar     = 1 / dcgain(sys_cl);
    sys_cl_ff = ss(A - B*K, B*N_bar, eye(3), zeros(3, 1));

    [y, ~] = lsim(sys_cl_ff, theta_cmd, t);
    theta_deg     = rad2deg(y(:, 1));
    delta_deg     = rad2deg(y(:, 3));
    delta_dot_dps = [0; diff(delta_deg) ./ diff(t')];

    fprintf('v = %4.1f m/s | q = %6.1f Pa | K = [%6.3f, %6.3f, %6.3f] | Peak Gimbal: %4.2f deg | Peak Slew: %5.1f deg/s\n', ...
            v, q, K(1), K(2), K(3), max(abs(delta_deg)), max(abs(delta_dot_dps)));

    subplot(3, 1, 1); hold on; grid on;
    plot(t, theta_deg, 'LineWidth', 1.5, 'DisplayName', sprintf('v = %.1f m/s', v));
    ylabel('Attitude \theta [deg]');
    title(sprintf('TVC Augmented LQR Step Response (\\tau = %.3f s, x_{gimbal} = %.3f m)', ...
          ctrl.tau, ctrl.x_gimbal));

    subplot(3, 1, 2); hold on; grid on;
    plot(t, delta_deg, 'LineWidth', 1.5);
    ylabel('Gimbal \delta [deg]');

    subplot(3, 1, 3); hold on; grid on;
    plot(t, delta_dot_dps, 'LineWidth', 1.5);
    ylabel('Slew Rate [deg/s]');
    xlabel('Time [s]');
end

subplot(3, 1, 1); legend('Location', 'southeast');
yline(5, 'k--', 'Command', 'HandleVisibility', 'off');
subplot(3, 1, 2);
yline(rad2deg(ctrl.max_def), 'r--', 'Max Deflection', 'HandleVisibility', 'off');
yline(-rad2deg(ctrl.max_def), 'r--', 'HandleVisibility', 'off');
subplot(3, 1, 3);
yline(rad2deg(ctrl.max_slew), 'r--', '300 deg/s Limit', 'HandleVisibility', 'off');
yline(-rad2deg(ctrl.max_slew), 'r--', '-300 deg/s Limit', 'HandleVisibility', 'off');

% Export C/C++ Gain Table for Flight Computer
fprintf('\n');
ctrl.exportCpp();
