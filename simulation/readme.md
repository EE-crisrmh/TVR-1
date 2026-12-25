# simulation

- `openrocket/`: openrocket models (`..._v1.0.ork` is the old 3 in airframe, `..._v1.1.ork` is the current 4 in airframe) and the data exports each team uses.
- `pid/`: tvc control sims, one folder per controller (pid, lqr, nonlinear) plus the firmware test vectors. See `pid/readme.md`.

Run `pid_sim.m` from inside `simulation/pid/pid_sim/` so it finds `data/`. It writes plots to `plots/` and, when enabled, `../test_vectors/pid_test_vectors.csv`.
