# 0002 gimbal travel limited to 5 deg

- status: decided
- date: 2026-09 (project start)
- owner: mechanical lead, with the simulations lead

## decision

the motor gimbals up to 5 deg in each of two axes. the control sims use a 5 deg deflection limit, and the firmware clamp enforces the same limit.

## why

five degrees is enough authority to correct small attitude errors in a model rocket and keeps the mechanism and the servo linkage simple. the control sims (pid, lqr, nonlinear) are built and tested with this limit and a 300 deg/s rate limit.

## other options considered

- a larger angle: more authority, but more mechanism travel, more servo torque and a harder packaging problem in a 4 in tube. nobody has argued for it.

## open questions

- the servo pick must actually deliver 5 deg at the needed rate under load.
- the pivot arm is about 0.26 m in openrocket v1.2 and 0.439 m in the pid sim. this needs reconciling, because it changes the control authority.

## what else this affects

servo choice, linkage geometry, the control gains, the firmware clamp value and the test vectors.
