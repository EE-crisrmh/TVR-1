#ifndef SERVO_LIMIT_H
#define SERVO_LIMIT_H

/* clamp a gimbal command (deg) to +/- TVR_GIMBAL_LIMIT_DEG.
   a nan command is treated as a fault and returns 0 (center). */
float servo_limit_apply(float cmd_deg);

#endif
