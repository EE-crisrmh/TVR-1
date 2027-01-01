# gimbal control

tvc control simulations for the g61w burn. one folder per controller, so you can tell at a glance what is what.

- `pid_sim/`: two-axis matlab pid sim (`pid_sim.m` original, `pid_sim_v1.2.m` uses the openrocket thrust curve)
  - `data/`: moment of inertia export from openrocket, thrust curve and thrust summary used by the sim
  - `plots/`: figures the sim saves
- `lqr/`: lqr design (`LQRv1.m`), its gain/state values (`LQR_Vals.csv`) and the todo list for it
- `nonlinear/`: nonlinear flight sim with the lqr (`nonlinear_flight_LQR.m`), dryden wind turbulence (`dryden_sim.m`), and the input data (`NonLinear_sim_val.csv`)
- `test_vectors/`: `pid_test_vectors.csv`, the reference the firmware pid port is tested against. columns: time (s), pitch error (deg), yaw error (deg), pitch deflection out (deg), yaw deflection out (deg)

run each script from inside its own folder so the relative paths work.
