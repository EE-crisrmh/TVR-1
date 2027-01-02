#include <math.h>
#include <stdio.h>

#include "flight_state.h"
#include "pid.h"
#include "servo_limit.h"
#include "tvr_config.h"

static int failures = 0;
static int skipped = 0;

#define CHECK(cond)                                                     \
    do {                                                                \
        if (!(cond)) {                                                  \
            printf("FAIL %s:%d  %s\n", __FILE__, __LINE__, #cond);      \
            failures++;                                                 \
        }                                                               \
    } while (0)

static void skip(const char *name, const char *why)
{
    printf("SKIP %s (%s)\n", name, why);
    skipped++;
}

/* ---- safety tests: these must always pass ---- */

static void test_servo_limit(void)
{
    CHECK(servo_limit_apply(0.0f) == 0.0f);
    CHECK(servo_limit_apply(2.5f) == 2.5f);
    CHECK(servo_limit_apply(99.0f) == TVR_GIMBAL_LIMIT_DEG);
    CHECK(servo_limit_apply(-99.0f) == -TVR_GIMBAL_LIMIT_DEG);
    CHECK(servo_limit_apply(NAN) == 0.0f);
    CHECK(servo_limit_apply(INFINITY) == TVR_GIMBAL_LIMIT_DEG);
    CHECK(servo_limit_apply(-INFINITY) == -TVR_GIMBAL_LIMIT_DEG);
}

static void test_fault_goes_to_failsafe(void)
{
    flight_inputs_t fault = {0.0f, 0.0f, 0.0f, true};
    flight_inputs_t ok = {0.0f, 0.0f, 0.0f, false};
    flight_state_t s;
    for (s = FLIGHT_PAD; s <= FLIGHT_LANDED; s++) {
        CHECK(flight_state_next(s, &fault) == FLIGHT_FAILSAFE);
    }
    /* failsafe is terminal, even when the fault clears */
    CHECK(flight_state_next(FLIGHT_FAILSAFE, &ok) == FLIGHT_FAILSAFE);
}

static void test_tvc_only_during_boost(void)
{
    CHECK(!flight_state_tvc_allowed(FLIGHT_PAD));
    CHECK(flight_state_tvc_allowed(FLIGHT_BOOST));
    CHECK(!flight_state_tvc_allowed(FLIGHT_COAST));
    CHECK(!flight_state_tvc_allowed(FLIGHT_DESCENT));
    CHECK(!flight_state_tvc_allowed(FLIGHT_LANDED));
    CHECK(!flight_state_tvc_allowed(FLIGHT_FAILSAFE));
}

/* ---- todo tests: turn these on as the code gets written ---- */

static void test_pid_vectors(void)
{
    /* todo: read simulation/Gimbal_Control/test_vectors/pid_test_vectors.csv,
       feed the pitch and yaw errors to pid_update and compare the deflection
       columns within a tolerance. */
    skip("test_pid_vectors", "pid_update not implemented");
}

static void test_state_transitions(void)
{
    /* todo: pad -> boost -> coast -> descent -> landed with recorded inputs */
    skip("test_state_transitions", "transitions not implemented");
}

int main(void)
{
    test_servo_limit();
    test_fault_goes_to_failsafe();
    test_tvc_only_during_boost();
    test_pid_vectors();
    test_state_transitions();

    printf("%d failed, %d skipped\n", failures, skipped);
    return failures ? 1 : 0;
}
