# 0002 gimbal travel limited to 5 deg

- status: decided
- date: set at project start (exact date not recorded)
- owner: mechanical lead, with the simulations lead

## decision

the motor gimbals up to 5 deg in each of two axes. the control sims use a 5 deg deflection limit, and the firmware clamp enforces the same limit.

## why

this is a baseline design parameter from the project basics. the control sims (pid, lqr, nonlinear) are built with this limit and a 300 deg/s rate limit. the reason for picking 5 deg over another value is not written down yet, so the owner should add it.

## other options considered

none recorded.

## open questions

- the servo pick must actually deliver 5 deg at the needed rate under load.
- the pivot arm is about 0.26 m in openrocket v1.2 and 0.439 m in the pid sim. this needs reconciling, because it changes the control authority.

## what else this affects

servo choice, linkage geometry, the control gains, the firmware clamp value and the test vectors.
