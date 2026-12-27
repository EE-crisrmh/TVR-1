classdef ESKF_Obj < handle
    % ESKF_Obj  15-State Error-State Extended Kalman Filter (No GNSS)
    % Frame: NED (+X North, +Y East, +Z Down)
    % Nominal state: p (3), v (3), q (4, scalar-first), ba (3), bg (3)

    properties
        % Nominal state
        p   double = zeros(3, 1)      % Position [m]
        v   double = zeros(3, 1)      % Velocity [m/s]
        q   double = [1; 0; 0; 0]     % Quaternion [qw; qx; qy; qz]
        ba  double = zeros(3, 1)      % Accel bias [m/s^2]
        bg  double = zeros(3, 1)      % Gyro bias [rad/s]

        % Covariance (15x15)
        P   double

        % Constants
        g_mag double = 9.80665
        g_ned double = [0; 0; 9.80665]

        % Process noise densities (continuous-time std, multiplied by dt in predict)
        sigma_a  double = 0.045            % [m/s^2] (matched to MPU-6050 100 Hz)
        sigma_g  double = deg2rad(0.065)   % [rad/s]
        sigma_ba double = 1e-4             % [m/s^2]
        sigma_bg double = 1e-5             % [rad/s]

        % Measurement noise covariances
        R_acc     double = (0.08)^2 * eye(3)  % [m/s^2]^2 (pad gravity + bias uncertainty)
        R_baro    double = (1.0)^2            % [m^2]
        gate_baro double = 9.0                % 1-DOF chi-square gate
    end

    methods
        function obj = ESKF_Obj(sigma_a, sigma_g)
            % Optional overrides for sensor noise (e.g. MPU-6050 vs ICM-42688-P)
            if nargin >= 1 && ~isempty(sigma_a), obj.sigma_a = sigma_a; end
            if nargin >= 2 && ~isempty(sigma_g), obj.sigma_g = sigma_g; end
            obj.reset();
        end

        function reset(obj)
            obj.p  = zeros(3, 1);
            obj.v  = zeros(3, 1);
            obj.q  = [1; 0; 0; 0];
            obj.ba = zeros(3, 1);
            obj.bg = zeros(3, 1);

            obj.P = diag([1^2 * ones(1,3), ...          % pos [m^2]
                          0.5^2 * ones(1,3), ...        % vel [(m/s)^2]
                          deg2rad(5)^2 * ones(1,3), ... % att [rad^2]
                          0.2^2 * ones(1,3), ...        % ba [(m/s^2)^2]
                          deg2rad(1)^2 * ones(1,3)]);   % bg [(rad/s)^2]
        end

        function predict(obj, a_m, w_m, dt)
            % a_m: specific force in body [m/s^2] (NED convention: upright = [0;0;-g])
            % w_m: angular rate in body [rad/s]
            a = a_m - obj.ba;
            w = w_m - obj.bg;
            R_bw = ESKF_Obj.quat2rotm_ned(obj.q);

            a_w   = R_bw * a + obj.g_ned;
            obj.p = obj.p + obj.v * dt + 0.5 * a_w * dt^2;
            obj.v = obj.v + a_w * dt;
            obj.q = ESKF_Obj.quat_norm(ESKF_Obj.quat_mul(obj.q, [1; 0.5 * w * dt]));

            % Error-state transition matrix F (15x15)
            F = eye(15);
            F(1:3,   4:6)   = eye(3) * dt;
            F(4:6,   7:9)   = -R_bw * ESKF_Obj.skew(a) * dt;
            F(4:6,   10:12) = -R_bw * dt;
            F(7:9,   7:9)   = eye(3) - ESKF_Obj.skew(w) * dt;
            F(7:9,   13:15) = -eye(3) * dt;

            Q_d = diag([zeros(1,3), ...
                        (obj.sigma_a^2  * dt) * ones(1,3), ...
                        (obj.sigma_g^2  * dt) * ones(1,3), ...
                        (obj.sigma_ba^2 * dt) * ones(1,3), ...
                        (obj.sigma_bg^2 * dt) * ones(1,3)]);

            obj.P = F * obj.P * F' + Q_d;
        end

        function updateGravity(obj, a_m)
            % Stationary pad update ONLY (unnormalized specific force + ba Jacobian)
            if abs(norm(a_m) - obj.g_mag) >= 0.5
                return;
            end
            R_bw  = ESKF_Obj.quat2rotm_ned(obj.q);
            a_hat = R_bw' * (-obj.g_ned);
            y_acc = (a_m - obj.ba) - a_hat;

            H_acc = zeros(3, 15);
            H_acc(:, 7:9)   = ESKF_Obj.skew(a_hat);
            H_acc(:, 10:12) = eye(3);

            obj.applyUpdate(y_acc, H_acc, obj.R_acc);
        end

        function updateBaro(obj, alt_m)
            % Scalar barometer altitude update [m], where alt = -p(3) in NED
            y_baro = (-alt_m) - obj.p(3);
            H_baro = zeros(1, 15);
            H_baro(3) = 1;

            S_b = H_baro * obj.P * H_baro' + obj.R_baro;
            if (y_baro^2 / S_b) < obj.gate_baro
                obj.applyUpdate(y_baro, H_baro, obj.R_baro);
            end
        end

        function [roll, pitch, yaw] = getEuler(obj)
            qw = obj.q(1); qx = obj.q(2); qy = obj.q(3); qz = obj.q(4);
            roll  = atan2(2*(qw*qx + qy*qz), 1 - 2*(qx^2 + qy^2));
            pitch = asin(max(-1, min(1, 2*(qw*qy - qz*qx))));
            yaw   = atan2(2*(qw*qz + qx*qy), 1 - 2*(qy^2 + qz^2));
        end

        function s = getSpeed(obj)
            s = norm(obj.v);
        end

        function w_corr = getCorrectedRate(obj, w_m)
            w_corr = w_m - obj.bg;
        end

        function sig3 = getAtt3SigmaDeg(obj)
            sig3 = rad2deg(3 * sqrt(diag(obj.P(7:9, 7:9))));
        end
    end

    methods (Access = private)
        function applyUpdate(obj, y, H, R)
            S  = H * obj.P * H' + R;
            K  = (obj.P * H') / S;
            dx = K * y;

            obj.p  = obj.p  + dx(1:3);
            obj.v  = obj.v  + dx(4:6);
            obj.q  = ESKF_Obj.quat_norm(ESKF_Obj.quat_mul(obj.q, [1; 0.5 * dx(7:9)]));
            obj.ba = obj.ba + dx(10:12);
            obj.bg = obj.bg + dx(13:15);

            I_KH  = eye(15) - K * H;
            obj.P = I_KH * obj.P * I_KH' + K * R * K'; % Joseph form
        end
    end

    methods (Static)
        function S = skew(v)
            S = [  0,   -v(3),  v(2);
                  v(3),   0,   -v(1);
                 -v(2),  v(1),   0  ];
        end

        function R = quat2rotm_ned(q)
            qw = q(1); qx = q(2); qy = q(3); qz = q(4);
            R = [1 - 2*(qy^2 + qz^2),   2*(qx*qy - qw*qz),   2*(qx*qz + qw*qy);
                 2*(qx*qy + qw*qz),   1 - 2*(qx^2 + qz^2),   2*(qy*qz - qw*qx);
                 2*(qx*qz - qw*qy),     2*(qy*qz + qw*qx), 1 - 2*(qx^2 + qy^2)];
        end

        function q = quat_mul(a, b)
            q = [a(1)*b(1) - a(2)*b(2) - a(3)*b(3) - a(4)*b(4);
                 a(1)*b(2) + a(2)*b(1) + a(3)*b(4) - a(4)*b(3);
                 a(1)*b(3) - a(2)*b(4) + a(3)*b(1) + a(4)*b(2);
                 a(1)*b(4) + a(2)*b(3) - a(3)*b(2) + a(4)*b(1)];
        end

        function q = quat_norm(q)
            q = q / norm(q);
        end
    end
end
