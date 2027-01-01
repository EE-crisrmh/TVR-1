# simulation

- `openrocket/`: openrocket models and the data exports each team uses. `TVC_101.6mm_motorcompare_v1.2.ork` is the current model (4 in airframe, placeholder masses). `tvc_10.16mm_g61w_v1.1.ork` is the older v1.1 and `tvc_76.2mm_g61w_v1.0.ork` is the old 3 in airframe.
- `Gimbal_Control/`: tvc control sims, one folder per controller (pid, lqr, nonlinear) plus the firmware test vectors. See `Gimbal_Control/readme.md`.
- `State Estimation/`: error-state kalman filter (eskf) and the hardware-in-the-loop (hil) sims.
- `sensor_fusion/`: earlier kalman filter scripts (`DvKalman.m`, `RunFilter.m`) and sample imu data.
- `recovery/`: descent and landing sim (`recovery.m`).
- `ltspice/`: circuit sims. See `ltspice/readme.md`.

Run `pid_sim.m` from inside `simulation/Gimbal_Control/pid_sim/` so it finds `data/`. It writes plots to `plots/` and, when enabled, `../test_vectors/pid_test_vectors.csv`.
