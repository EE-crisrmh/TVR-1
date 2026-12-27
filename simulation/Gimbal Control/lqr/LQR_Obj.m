classdef LQR_Obj
    % TVC_LQR  Gain-scheduled augmented LQR model & flight parameters
    % Usage:
    %   ctrl = TVC_LQR();                         % uses defaults
    %   ctrl = TVC_LQR('NonLinear_sim_val.csv', 0.04);  % custom CSV & tau

    properties
        % --- CSV / Trajectory Data (Burn Phase) ---
        filename  char
        t_csv     double
        v_csv     double
        m_b       double
        I_b       double
        CP_b      double
        CG_b      double
        T_b       double
        t_start   double
        t_end     double

        % --- Mechanical & Aero Specs ---
        D         double = 0.102        
        S_ref     double                
        rho       double = 1.225        
        x_gimbal  double = 0.930        
        C_Na      double = 8.93         
        C_mq      double = 0.011        

        % --- Actuator Specs (X06 @ 6.0 V) ---
        tau       double = 0.055        
        max_def   double = deg2rad(5)   
        max_slew  double = deg2rad(300) 
        deadband  double = deg2rad(0.12)

        % --- Bryson's Rule Weights ---
        theta_max     double = deg2rad(2)
        theta_dot_max double = deg2rad(30)
        delta_max     double = deg2rad(5)
        u_max         double = deg2rad(5)
        Q             double
        R             double

        % --- Gain Schedule ---
        v_bp      double = [0, 25, 50, 72.8]
        K_table   double

        % --- Nominal (Peak-Thrust) Snapshot ---
        I_nom     double
        SM_nom    double
        l_nom     double
        T_nom     double
    end

    methods
        function obj = LQR_Obj(filename, tau)
            if nargin >= 1 && ~isempty(filename)
                obj.filename = filename;
            else
                obj.filename = 'NonLinear_sim_val_H123W8.csv';
            end
            if nargin >= 2 && ~isempty(tau)
                obj.tau = tau;
            end

            obj.S_ref = pi * (obj.D / 2)^2;

            % Load & parse OpenRocket CSV
            raw     = readmatrix(obj.filename, 'CommentStyle', '#');
            t_all   = raw(:, 1);
            v_all   = raw(:, 2);
            mass_kg = raw(:, 4) / 1000;
            I_yy    = raw(:, 5);
            x_CP_m  = raw(:, 7) / 100;
            x_CG_m  = raw(:, 8) / 100;
            T_N     = raw(:, 9);

            burn_idx  = find(T_N > 0);
            obj.t_csv = t_all(burn_idx);
            obj.v_csv = v_all(burn_idx);
            obj.m_b   = mass_kg(burn_idx);
            obj.I_b   = I_yy(burn_idx);
            obj.CP_b  = x_CP_m(burn_idx);
            obj.CG_b  = x_CG_m(burn_idx);
            obj.T_b   = T_N(burn_idx);

            % Fill initial NaN values in CP
            first_valid_CP = find(~isnan(obj.CP_b), 1, 'first');
            obj.CP_b(1:first_valid_CP-1) = obj.CP_b(first_valid_CP);

            obj.t_start = obj.t_csv(1);
            obj.t_end   = obj.t_csv(end);

            % Peak-thrust nominal parameters
            [~, peak_idx] = max(obj.T_b);
            obj.I_nom  = obj.I_b(peak_idx);
            obj.SM_nom = obj.CP_b(peak_idx) - obj.CG_b(peak_idx);
            obj.l_nom  = obj.x_gimbal - obj.CG_b(peak_idx);
            obj.T_nom  = obj.T_b(peak_idx);

            % Compute Bryson Q/R and LQR gain table
            obj = obj.computeGainTable();
        end

        function obj = computeGainTable(obj)
            obj.Q = diag([1/obj.theta_max^2, ...
                          1/obj.theta_dot_max^2, ...
                          1/obj.delta_max^2]);
            obj.R = 1 / obj.u_max^2;

            n_bp = length(obj.v_bp);
            obj.K_table = zeros(n_bp, 3);

            for i = 1:n_bp
                v = obj.v_bp(i);
                q = 0.5 * obj.rho * v^2;

                M_alpha = -(q * obj.S_ref * obj.C_Na * obj.SM_nom) / obj.I_nom;
                M_q     = -(q * obj.S_ref * obj.D * obj.C_mq * (obj.D / (2 * max(v, 1)))) / obj.I_nom;
                M_delta =  (obj.T_nom * obj.l_nom) / obj.I_nom;

                A = [0, 1, 0; M_alpha, M_q, M_delta; 0, 0, -1/obj.tau];
                B = [0; 0; 1/obj.tau];
                obj.K_table(i, :) = lqr(A, B, obj.Q, obj.R);
            end
        end

        function p = getPlantAt(obj, t)
            % Interpolate vehicle properties at time t
            p.v     = interp1(obj.t_csv, obj.v_csv, t, 'linear', 'extrap');
            p.T     = interp1(obj.t_csv, obj.T_b,   t, 'linear', 'extrap');
            p.m     = interp1(obj.t_csv, obj.m_b,   t, 'linear', 'extrap');
            p.I     = interp1(obj.t_csv, obj.I_b,   t, 'linear', 'extrap');
            p.CG    = interp1(obj.t_csv, obj.CG_b,  t, 'linear', 'extrap');
            p.CP    = interp1(obj.t_csv, obj.CP_b,  t, 'linear', 'extrap');
            p.SM    = p.CP - p.CG;
            p.l_TVC = obj.x_gimbal - p.CG;
        end

        function K_now = getGain(obj, v_air)
            v_clamped = min(max(v_air, obj.v_bp(1)), obj.v_bp(end));
            K_now = [interp1(obj.v_bp, obj.K_table(:,1), v_clamped), ...
                     interp1(obj.v_bp, obj.K_table(:,2), v_clamped), ...
                     interp1(obj.v_bp, obj.K_table(:,3), v_clamped)];
        end

        function [u_cmd, delta_est_next] = stepController(obj, v_air, theta, theta_dot_meas, delta_est, dt)
            K_now = obj.getGain(v_air);
            u_raw = -(K_now(1)*theta + K_now(2)*theta_dot_meas + K_now(3)*delta_est);
            u_cmd = max(-obj.max_def, min(obj.max_def, u_raw));
            delta_est_next = delta_est + (dt / obj.tau) * (u_cmd - delta_est);
        end

        function exportCpp(obj)
            n_bp = length(obj.v_bp);
            fprintf('// --- Copy-paste into flight computer firmware (tau = %.3f s) ---\n', obj.tau);
            fprintf('const float V_BREAKPOINTS[%d] = { ', n_bp);
            fprintf('%.1ff', obj.v_bp(1));
            for i = 2:n_bp, fprintf(', %.1ff', obj.v_bp(i)); end
            fprintf(' };\nconst float K_LQR[%d][3] = {\n', n_bp);
            for i = 1:n_bp
                comma = ''; if i < n_bp, comma = ','; end
                fprintf('    { %.4ff, %.4ff, %.4ff }%s // v = %.1f m/s\n', ...
                        obj.K_table(i,1), obj.K_table(i,2), obj.K_table(i,3), comma, obj.v_bp(i));
            end
            fprintf('};\n');
        end
    end
end
