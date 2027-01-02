#ifndef PID_H
#define PID_H

typedef struct {
    float kp, ki, kd;
    float integral;
    float prev_error;
    float out_limit;     /* output clamp, deg */
} pid_ctrl_t;

void  pid_init(pid_ctrl_t *p, float kp, float ki, float kd, float out_limit);

/* one controller step. error in deg, dt in s, returns deflection in deg.
   todo: implement and match simulation/Gimbal_Control/test_vectors/pid_test_vectors.csv */
float pid_update(pid_ctrl_t *p, float error, float dt);

#endif
