#ifndef TVR_CONFIG_H
#define TVR_CONFIG_H

/* limits and constants in one place. values marked todo are not confirmed. */

/* gimbal travel limit per axis, in degrees (see decisions/0002) */
#define TVR_GIMBAL_LIMIT_DEG 5.0f

/* gimbal rate limit in deg/s used in the control sims (todo: confirm with servo pick) */
#define TVR_GIMBAL_RATE_LIMIT_DPS 300.0f

/* control loop period in seconds (todo: set with the simulations lead) */
#define TVR_LOOP_DT_S 0.01f

#endif
