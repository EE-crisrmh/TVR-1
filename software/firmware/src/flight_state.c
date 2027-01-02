#include "flight_state.h"

flight_state_t flight_state_next(flight_state_t current, const flight_inputs_t *in)
{
    if (in->fault || current == FLIGHT_FAILSAFE) {
        return FLIGHT_FAILSAFE;
    }

    switch (current) {
    case FLIGHT_PAD:
        /* todo: to BOOST when accel_z stays above a threshold for N samples */
        break;
    case FLIGHT_BOOST:
        /* todo: to COAST on burnout (accel drops) */
        break;
    case FLIGHT_COAST:
        /* todo: to DESCENT at apogee (vel_z crosses zero), confirm with the baro */
        break;
    case FLIGHT_DESCENT:
        /* todo: to LANDED when altitude and velocity are steady */
        break;
    case FLIGHT_LANDED:
    default:
        break;
    }
    return current;
}

bool flight_state_tvc_allowed(flight_state_t s)
{
    /* the tvc steers during the burn only */
    return s == FLIGHT_BOOST;
}
