#ifndef FLIGHT_STATE_H
#define FLIGHT_STATE_H

#include <stdbool.h>

typedef enum {
    FLIGHT_PAD,
    FLIGHT_BOOST,
    FLIGHT_COAST,
    FLIGHT_DESCENT,
    FLIGHT_LANDED,
    FLIGHT_FAILSAFE      /* gimbal centered, no steering, keep logging */
} flight_state_t;

typedef struct {
    float accel_z_mps2;  /* todo: define frame and sign with the sensor fusion team */
    float altitude_m;
    float vel_z_mps;
    bool  fault;         /* any fault: sensor, attitude, watchdog, low battery */
} flight_inputs_t;

/* next state given the current one and the latest inputs.
   a fault from any state goes to FLIGHT_FAILSAFE, and failsafe is terminal. */
flight_state_t flight_state_next(flight_state_t current, const flight_inputs_t *in);

/* true only in the states where the tvc is allowed to steer */
bool flight_state_tvc_allowed(flight_state_t s);

#endif
