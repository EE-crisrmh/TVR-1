#include "servo_limit.h"
#include "tvr_config.h"

float servo_limit_apply(float cmd_deg)
{
    if (cmd_deg != cmd_deg) {           /* nan: never pass it to a servo */
        return 0.0f;
    }
    if (cmd_deg > TVR_GIMBAL_LIMIT_DEG) {
        return TVR_GIMBAL_LIMIT_DEG;
    }
    if (cmd_deg < -TVR_GIMBAL_LIMIT_DEG) {
        return -TVR_GIMBAL_LIMIT_DEG;
    }
    return cmd_deg;
}
