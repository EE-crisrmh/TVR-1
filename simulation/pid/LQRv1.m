clear; clc; close all;

%Rocket & Servo Specs
m_loaded = 1.1503;
m_burn   = 1.0890;
D        = 0.102;
S_ref    = pi * (D/2)^2;
rho      = 1.225;


I_yy     = 0.189;
x_CG     = 0.5637;
x_CP     = 0.6891;
SM       = x_CP - x_CG;


C_Na     = 8.92;
C_mq     = 0.01;


T_nom    = 81.037;
x_gimbal = 0.930;
l_TVC    = x_gimbal - x_CG;
tau      = 0.055;
max_def  = deg2rad(5);
max_slew = deg2rad(300);


%2. LQR Table 
theta_max     = deg2rad(2);
theta_dot_max = deg2rad(30);
delta_max     = deg2rad(5);
u_max         = deg2rad(5);


Q = diag([1 / theta_max^2, ...
          1 / theta_dot_max^2, ...
          1 / delta_max^2]);
R = 1 / u_max^2;



v_bp = [0, 25, 50, 72.8];
n_bp = length(v_bp);

K_table = zeros(n_bp, 3);
figure('Name', 'Closed-Loop Step Response (5 deg Command)', 'Position', [100, 100, 1000, 600]);

t = 0:0.002:1.5;                   
theta_cmd = deg2rad(5) * ones(size(t));

for i = 1:n_bp
    v = v_bp(i);
    q = 0.5 * rho * v^2;

    M_alpha = -(q * S_ref * C_Na * SM) / I_yy;
    M_q     = -(q * C_mq) / I_yy;
    M_delta =  (T_nom * l_TVC) / I_yy;

    A = [0,       1,    0;
         M_alpha, M_q,  M_delta;
         0,       0,   -1/tau];
    B = [0; 0; 1/tau];
    C = [1, 0, 0];

    K = lqr(A, B, Q, R);
    K_table(i, :) = K;

    sys_cl = ss(A - B*K, B, C, 0);
    N_bar  = 1 / dcgain(sys_cl);
    sys_cl_ff = ss(A - B*K, B*N_bar, eye(3), zeros(3,1));

    [y, ~] = lsim(sys_cl_ff, theta_cmd, t);
    theta_deg     = rad2deg(y(:,1));
    delta_deg     = rad2deg(y(:,3));
    delta_dot_dps = [0; diff(delta_deg) ./ diff(t')];

    fprintf('v = %4.1f m/s | q = %6.1f Pa | K = [%6.3f, %6.3f, %6.3f] | Peak Gimbal: %4.2f deg | Peak Slew: %5.1f deg/s\n', ...
            v, q, K(1), K(2), K(3), max(abs(delta_deg)), max(abs(delta_dot_dps)));

    subplot(3, 1, 1); hold on; grid on;
    plot(t, theta_deg, 'LineWidth', 1.5, 'DisplayName', sprintf('v = %.1f m/s', v));
    ylabel('Attitude \theta [deg]');
    title('TVC Augmented LQR Step Response (Updated Specs)');

    subplot(3, 1, 2); hold on; grid on;
    plot(t, delta_deg, 'LineWidth', 1.5);
    ylabel('Gimbal \delta [deg]');

    subplot(3, 1, 3); hold on; grid on;
    plot(t, delta_dot_dps, 'LineWidth', 1.5);
    ylabel('Slew Rate [deg/s]');
    xlabel('Time [s]');
end

subplot(3,1,1); legend('Location', 'southeast');
yline(5, 'k--', 'Command', 'HandleVisibility', 'off');
subplot(3,1,2);
yline(rad2deg(max_def), 'r--', 'Max Deflection', 'HandleVisibility', 'off');
yline(-rad2deg(max_def), 'r--', 'HandleVisibility', 'off');
subplot(3,1,3);
yline(rad2deg(max_slew), 'r--', '300 deg/s Limit', 'HandleVisibility', 'off');
yline(-rad2deg(max_slew), 'r--', '-300 deg/s Limit', 'HandleVisibility', 'off');

% 4. Export C/C++ Gain Table for Flight Computer
fprintf('\n// --- Copy-paste into flight computer firmware ---\n');
fprintf('const float V_BREAKPOINTS[%d] = { %.1ff, %.1ff, %.1ff, %.1ff };\n', n_bp, v_bp);
fprintf('const float K_LQR[%d][3] = {\n', n_bp);
for i = 1:n_bp
    fprintf('    { %.4ff, %.4ff, %.4ff }%s // v = %.1f m/s\n', ...
            K_table(i,1), K_table(i,2), K_table(i,3), ...
            ternary(i < n_bp, ',', ''), v_bp(i));
end
fprintf('};\n');

function out = ternary(cond, a, b)
    if cond, out = a; else, out = b; end
end
