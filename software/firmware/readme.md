# firmware

flight firmware for the stm32f405, written in plain c99 so the logic builds and tests on a laptop. this is a skeleton: the structure, the safety rules and the tests that guard them are here, and the rest is marked `todo` for the software team to build.

## layout

| file | what it is | state |
| --- | --- | --- |
| `include/tvr_config.h` | limits and constants in one place | values to confirm |
| `src/servo_limit.c` | clamp on the gimbal command | done, safety critical |
| `src/flight_state.c` | flight phase state machine | skeleton, transitions are todo |
| `src/pid.c` | pid controller | skeleton, math is todo |
| `tests/` | host tests, no hardware needed | safety tests pass, todo tests are skipped |

hardware access (imu, servos, radio, flash, timers) is not here yet. keep it out of the files above so they stay testable. put it in its own `hal/` folder behind small functions.

## run the tests

```
cd software/firmware
make test
```

needs `gcc` and `make`. github runs the same command on every pull request.

## rules for this code

- if the controller faults, the gimbal goes to center and stays there. `servo_limit` and the `fault` handling in `flight_state` must never be bypassed.
- the gimbal command is clamped in one place, `servo_limit_apply`, right before it goes to the servo.
- the tvc only steers during the burn. before ignition and after burnout the command is zero.
- no dynamic memory, no recursion, and no blocking calls in the control loop.
- a watchdog must reset the chip if the loop stalls (hal, todo).
- every todo should become a test first, then code.

## todo list

1. `pid.c`: implement `pid_update` and match `simulation/Gimbal_Control/test_vectors/pid_test_vectors.csv` (enable `test_pid_vectors`).
2. `flight_state.c`: fill in the transitions (pad to boost on acceleration, boost to coast on burnout, and so on) with the sensor thresholds agreed with the simulations and electrical leads.
3. add `hal/` with imu, servo, radio and watchdog.
4. add data logging, and decide packet and logging rates with the comms lead.
5. decide the `TVR_TVC_ENABLE_WINDOW` rule (gate control to rail exit, see the simulations team).
