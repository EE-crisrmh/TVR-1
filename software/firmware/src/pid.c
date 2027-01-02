#include "pid.h"

void pid_init(pid_ctrl_t *p, float kp, float ki, float kd, float out_limit)
{
    p->kp = kp;
    p->ki = ki;
    p->kd = kd;
    p->integral = 0.0f;
    p->prev_error = 0.0f;
    p->out_limit = out_limit;
}

float pid_update(pid_ctrl_t *p, float error, float dt)
{
    (void)p;
    (void)error;
    (void)dt;
    /* todo: p + i + d terms, anti-windup, and the same filtering as pid_sim.m */
    return 0.0f;
}
