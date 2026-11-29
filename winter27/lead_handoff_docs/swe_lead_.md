# tvr-1 swe lead handoff

How to read the labels:
- [SEEN] = I opened the file or ran the code and saw it.
- [DOC] = stated in a project handoff or readme, not checked against code.
- [GUESS] = my inference or a proposal. Not a team decision.
- [STALE?] = probably out of date, check before relying on it.

---

## 1. The big picture (read this first)

**The software that exists lives only in Christie's repo, not in the main repo.** Christie built a working flight-software skeleton (C firmware that runs on a laptop, a Python ground station, unit tests, CI) in her repo during Oct 21-28. The main repo's software/ folder has only a readme and an empty tests/ folder [SEEN]. Nothing from Christie's repo has been merged into the main repo. She said no to being a lead and graduates winter 2027 [DOC], so the first job is to take over her work and bring it into the main repo.

**No code runs on the STM32F405 yet.** Everything is host-built (gcc/clang on a laptop). There are no hardware drivers, no servo output, no flash logging, no watchdog, no startup/main loop [SEEN: none of these exist in firmware/].

**The control chain has a hole in the middle.** The tvc module takes pitch and yaw in degrees as input, but nothing in C produces them. The C Kalman filter estimates altitude only. Ethan's newer MATLAB filter (main repo, simulation/sensor_fusion/DvKalman.m) has attitude estimation, and it has not been ported [SEEN].

---

## 2. Project overview

- TVR-1 (also called Rocket 0): student-built thrust-vector-controlled model rocket. 4 in fiberglass airframe, about 101 cm long, AeroTech G61W-6 motor, 5 deg gimbal, STM32F405 flight computer, motor-ejection recovery [DOC].
- TVC steers only during the motor burn (about 2 s). The parachute does the landing. If the controller does nothing or does the wrong thing, the rocket must still be safe [DOC, project rule].
- Launch target: summer 2027 (mid-July to August). Gates: design freeze end of March, integration review June, flight readiness review early July [DOC: main repo ownership.md, labeled "proposed"].
- Vehicle numbers from the OpenRocket v1.1 model [DOC]: 1150 g loaded, 960 g without motor, CG 57.1 cm, CP 70.2 cm, 1.29 cal, apogee about 266 m, max speed about 72.8 m/s. Motor average thrust is quoted as 61 N in one place and 55.3 N in another (see section 9).
- Electronics [DOC]: STM32F405, ICM-42688-P IMU, barometer, 3S LiPo (Spektrum SPMX3003SJ30), LoRa radio (ownership.md says RYLR998), 2 servos. PCB design is in KiCad (main repo, hardware/KiCAD/TVC_LoraM.kicad_*) [SEEN: files exist].

---

## 3. Repos: what is where

There are two repos with different layouts. They have diverged.

| | Christie's repo (Christiewmy1/tvr-1) | Main repo (EE-crisrmh/tvr-1) |
|---|---|---|
| Last commit | 2026-10-28 (60 commits, 13 merged PRs) [SEEN] | 2026-11-26 [SEEN] |
| Software | firmware/, ground/, tests/, Makefile, CI with C and Python tests [SEEN] | software/readme.md and empty software/tests/ only [SEEN] |
| Simulation folder | Simulation/ (capital S, old names) | simulation/ (lowercase, openrocket/, pid/, sensor_fusion/, recovery/) |
| Docs and ownership | README with software build steps | readme.md, ownership.md, contributing.md, electrical-and-sims-plan.md |
| Newer team work | none | OpenRocket v1.1 (4 in), pid_sim_v1.2.m, Ethan's attitude Kalman filter, KiCad flight computer files, mechanical gimbal images |
| CI | make test + pytest | only runs pytest if software/tests/test_*.py exists; otherwise prints "No Python tests yet." So CI currently tests nothing in the main repo [SEEN] |

Main repo rules (contributing.md) [SEEN]: lowercase file and folder names, branch names like software/state-machine, PR into main, a lead reviews, checks must pass, keep each folder to its own area, no build output committed. Christie's repo does not follow these: capital-S Simulation/, README.md in capitals, feature/ branch names.

**Recommended first move [GUESS]:** move firmware/, ground/, tests/, Makefile and the C and Python CI jobs into the main repo (probably under software/firmware, software/ground, software/tests, or keep top-level folders and update the readme), lowercase everything, and delete the duplicate sim data that now exists in simulation/. Do this as one reviewed PR with history preserved if possible. Ask Cris which folder layout he wants first.

---

## 4. What is done (Christie's repo) [SEEN unless noted]

I ran `make test` and pytest on 2026-11-29 from a fresh clone. Results: all 7 C test binaries pass (82 tests, 0 failures: kf 7, flight replay 12, flight state 32, pid 11, smoke 2, telemetry 10, tvc 8) and pytest passes 76 tests (3.12 not required; ran on the local Python). Warnings only. This confirms the code builds and the tests pass on a laptop, not that it works on hardware.

| Module | File | What it does | Notes |
|---|---|---|---|
| State machine | firmware/src/flight_state.c | PAD -> BOOST -> COAST -> APOGEE -> DESCENT -> LANDED, forward only. Each transition needs its condition to hold for a set time. Handles sensor dropouts and millisecond clock wrap. | Thresholds in config.h. Launch: axial accel above 3.0 g for 50 ms. Burnout: below 0.0 g for 50 ms, at least 1000 ms after launch. BOOST timeout: forces COAST 3000 ms after launch. Apogee: 2.0 m below running max for 100 ms. Landed: altitude band 1.0 m and accel within 0.2 g of 1 g for 2000 ms. |
| Gimbal PID | firmware/src/pid.c | Per-axis PID plus a cone limit (combined pitch/yaw command capped at 5 deg, direction kept). | Gains Kp 0.8, Ki 0.05, Kd 0.15, identical in Christie's PID_sim_TwoAxis.m and Cris's pid_sim_v1.2.m. Described in the MATLAB as untuned starting points. Matches the MATLAB test vectors. No anti-windup and the first derivative term spikes (documented in pid.h). |
| TVC wrapper | firmware/src/tvc.c | Runs the PIDs only in BOOST, resets them on entering BOOST, outputs 0 outside BOOST, outputs 0 if an angle is NaN. | GIMBAL_DIRECTION_SIGN is a placeholder (+1). |
| Altitude Kalman filter | firmware/src/altitude_kf.c | Ports Ethan's DvKalman.m v2 (dt-based process noise). Starts at the first reading with zero velocity. | Altitude and vertical velocity only. Test checks it against MATLAB vectors and an OpenRocket flight. In the replay test, velocity crosses zero at 8.79 s vs OpenRocket apogee at 7.64 s (1.15 s late, that is the filter lag against a noise-free sim; worst descent velocity error 0.42 m/s). Treat that lag as a finding to review, not a pass. |
| Telemetry | firmware/src/telemetry.c, docs/packet_spec.md | ASCII packet, max 60 chars, CRC-16/CCITT-FALSE, scaled integers, 5 Hz plus one on every state change. | Spec is DRAFT v1. Sign-off table still lists owners who are no longer on the project; Comms should take over sign-off. |
| Ground station | ground/ground_station/ | Parses and validates packets, counts drops by reason, writes CSV logs, replays a recorded log, live matplotlib dashboard (altitude, state, RSSI, no-data warning). | Pyserial for the real dongle (--port). Not tested with a real LoRa dongle. |
| Tests and CI | tests/, ground/tests/, .github/workflows/ci.yml | Unity C tests, pytest, flight replay from OpenRocket CSV, CI check that sample log matches the C encoder. | Compiler flags -std=c99 -Wall -Wextra -Werror. No malloc, no OS calls. |

Design choices worth keeping [SEEN]: all thresholds live in config.h; unconfirmed values are tagged TODO(placeholder) (`grep -rn "TODO(placeholder)" firmware/` lists them, 5 remain); hardware access is meant to be a separate layer calling into these modules.

---

## 5. What is open, with priorities

P0 = blocks a flight-safe system. P1 = blocks bench/HIL tests in spring. P2 = needed before summer. These priorities are my proposal [GUESS]; confirm with Cris.

**P0**
1. Attitude estimate. tvc_update needs pitch/yaw tilt, and no C module produces it. Port Ethan's attitude filter (simulation/sensor_fusion/DvKalman.m, signature takes gyro rates, accel, azimuth) once Ethan hands over a spec. Blocked on Ethan (his plan says sensor fusion v2 with accel and gyro in winter, spec to software in spring).
2. Failsafes (section 8): watchdog, tilt-excursion abort, arming and servo-safe-on-boot, sensor-loss behavior in BOOST. None exist.
3. Confirm gimbal sign convention and servo mapping with mechanical. GIMBAL_DIRECTION_SIGN is a placeholder, and the pitch/yaw sign must also match the IMU axes. A wrong sign in flight drives the rocket away from vertical. Needs a bench test, not just a config value.

**P1**
4. Merge Christie's work into the main repo and fix CI (section 3).
5. Hardware layer on STM32F405: clocks, IMU (ICM-42688-P, SPI or I2C per the board), barometer, servo PWM, ADC for battery, LoRa UART, flash logging. Choose toolchain (STM32CubeIDE/HAL or arm-none-eabi-gcc with CMake) [GUESS: nothing is decided]. Needs the real KiCad schematic and pinout from Ethan.
6. Main loop and timing: fixed-rate control step (the sim uses 1 kHz; the real rate depends on the IMU and is not chosen), sensor read, estimator, state machine, TVC, servo write, log write, telemetry.
7. Onboard flash logging at full rate with a stable format, plus a post-flight parser. Telemetry is for live monitoring only; the log is the record.
8. Hardware-in-the-loop harness: feed OpenRocket and MATLAB flights (with noise) into the real board, record servo output, compare with the sim.
9. Rerun tests against current data. Christie's replay uses data copied before the 4 in rebuild for one flight (tests/data/openrocket_flight.csv equals the main repo's older simulation/openrocket/software_or_data.csv; the newer software_or_data_updated.csv in the main repo is not in her tests) [SEEN]. Re-export and re-baseline after Ethan's OpenRocket model is final.
10. Placeholders to resolve (config.h): LoRa max payload and telemetry rate, landed tolerance, gimbal sign.

**P2**
11. Telemetry spec sign-off (needs a new comms/ground owner), add pitch/yaw source and servo command fields if wanted, add arm state and fault flags.
12. Ground station pad-ready screen: go/no-go health display, fast post-flight export (ownership.md summer item).
13. Anti-windup and derivative filtering in the PID, only after tuning with servo lag and sensor noise in the sim.
14. Pyro/ejection question: ownership.md and the PCB plan list a pyro channel, but the handoff docs say recovery is by motor ejection, not a flight-computer channel. Decide whether firmware controls any pyro at all. Default [GUESS]: it does not. Any black powder or e-match work is a safety item for Cris and the launch safety owner before it touches firmware.

---

## 6. How to build and test

Requirements: gcc or clang, make, Python 3.9+. [SEEN: worked from a clean clone]

```
# C unit tests (82 tests)
make test
make clean

# Python ground station tests
cd ground
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt     # matplotlib 3.9.4, pyserial 3.5, pytest 8.3.5
python -m pytest                    # 76 tests

# Replay a recorded flight
python -m ground_station --replay tests/data/sample_flight_raw.csv --fast --no-plot

# Regenerate the sample log from the C encoder (CI fails if it is out of date)
make sample-log
```

CI (Christie's repo) runs `make test`, checks the sample log is up to date, then runs pytest. The main repo's CI does not run any of this yet.

Not tested at all: anything on the STM32, the real radio, real sensor noise.

---

## 7. Bench and HIL test plan

Everything below is a **proposal [GUESS]** with starting pass/fail numbers. The numbers marked * need real data (IMU noise, servo specs, loop rate) before they are final. Run every test with the motor absent and no ignitable material on the bench.

| # | Test | How | Pass criteria |
|---|---|---|---|
| T1 | Host unit and replay tests in CI | make test, pytest on every push | All pass. New function = new test. |
| T2 | MATLAB-to-C match | PID and KF vectors from the sims | PID output within 1e-3 deg of MATLAB vectors (the existing tests do this; confirm the tolerance in test_pid.c). KF within the existing test tolerance. |
| T3 | Timing on the STM32 | Toggle a GPIO each loop, scope it | Control step jitter under 5% of the period*; worst-case loop time under 50% of the period* (rate not yet chosen). |
| T4 | Sensor bring-up | Read IMU and baro on the board, log 10 min on the bench | IMU gyro bias and noise recorded and fed back to the sim; no stuck or invalid samples; baro altitude drift recorded. |
| T5 | State machine on the board, bench replay | Stream a recorded flight (accel, baro) in over UART or SPI emulation | Same state sequence and transition times as the host test, within one sample. |
| T6 | Servo output | Command known angles, measure gimbal angle with a protractor or inclinometer | Commanded vs measured within the mechanical tolerance*; never exceeds the 5 deg cone; sign matches the convention in section 5 item 3. |
| T7 | Tilt table, attitude estimate | Tilt the board through known angles and rates (Ethan's plan includes a tilt-table test) | Estimated tilt within 1 deg* of the table over the test range; no drift above 0.5 deg/min* when still. |
| T8 | Closed-loop HIL | Real board runs the firmware; a PC runs the plant model, feeds simulated IMU/baro, reads servo commands | Simulated rocket stays within the sim's attitude envelope; settling time and deflection comparable to pid_thrust_summary.csv (settling both axes within 0.1 deg in about 0.5 s in the sim). |
| T9 | Fault injection (section 8) | Unplug IMU, freeze baro, corrupt a sample, hang the main loop, drop power | Each fault produces the expected failsafe behavior and a log entry. Gimbal ends centered or frozen safe. |
| T10 | Flash log round trip | Run a 5 min scenario, dump, parse | Zero lost records; timestamps monotonic; parser output matches live telemetry. |
| T11 | Telemetry link | Dongle to ground station, then range test with the antenna inside a mockup airframe | Under 1% corrupt packets accepted (CRC), drop counts match sequence gaps, no-data warning appears within 1 s of cut-off. |
| T12 | Battery and power | Run the full firmware on the real battery for pad wait plus flight (Ethan owns the endurance test) | No brownout reset; battery voltage logged. |

Gate to flight [GUESS]: T1-T12 pass, then a ground test with the full airframe and dummy motor mass, with the safety owner present.

---

## 8. Failsafes and watchdogs

**What exists in code now** [SEEN]:
- The gimbal command is 0 outside BOOST.
- Combined deflection is capped at 5.0 deg by the cone limit.
- NaN pitch or yaw gives 0 command for that step.
- Boost timeout: if burnout is not detected within 3.0 s of launch, the state machine forces COAST (nominal burn is 2.04 s).
- A sensor gap over 100 ms resets any hold in progress; invalid samples are skipped.
- No dynamic memory, no OS calls.

**What is missing and should be built** (all [GUESS], for team review):
1. Hardware watchdog (STM32 independent watchdog, IWDG). Kick it only from the main control loop after a full pass; on reset, boot into a safe state (servos centered, TVC disabled) and never re-arm TVC mid-flight. Timeout to be set from the loop rate* (a few loop periods).
2. Attitude abort. If estimated tilt from vertical exceeds a limit during BOOST (value to be set from the sim and mechanical, for example well above the largest disturbance in simulation*), center the gimbal and stop TVC for the rest of the flight. A frozen or runaway filter should not keep steering.
3. Estimator health. If the attitude estimator reports invalid, saturated, or its covariance blows up, treat attitude as NaN (the tvc module already outputs 0).
4. Arming. The gimbal must not move on power-up or on the pad until the arming switch is on and the system is in PAD with valid sensors. Servo outputs stay disabled (or held centered) before arming. Arming design belongs to Ethan; software must match it.
5. Launch-detect robustness. A false launch detect on the pad (a bump over 3 g for 50 ms) would start TVC. Consider adding a second condition such as barometric altitude change or a minimum sustained duration, and test with recorded handling and vibration data.
6. BOOST exit if IMU is invalid. Currently invalid accel samples are skipped and the 3 s timeout is the only backup. Decide whether TVC should disable immediately on sensor loss rather than waiting.
7. Servo limits in the output layer, independent of the control math. The PWM stage should clamp to the mechanical limit even if software upstream produces a bad number.
8. Brownout. Enable brownout reset or detection; log resets with a reason code and keep a reset counter in the log.
9. Logging of every fault flag, so a failed flight is explainable.

Remember the rule that governs all of the above: the rocket must be safe if TVC does nothing or does the wrong thing. Recovery is motor ejection, so software cannot cause or prevent parachute deployment. A software failure should cost a good flight, not safety. Rail-exit speed, minimum stability margin and the safe-distance rules are Cris's and the launch safety owner's calls, not software's.

---

## 9. Stale or unclear items found

1. **Pivot lever arm.** Christie's PID_sim_TwoAxis.m uses CG_TO_NOZZLE = 0.394 m (3 in airframe). Main repo pid_sim_v1.2.m uses 0.439 m (101 cm - 57.1 cm), flagged in its comment as "CHECK against the new gimbal pivot location". The Onshape draft uses a pivot 70 mm from the aft end of the motor mount; the two are not reconciled [DOC]. Gains are the same in both files, so the C code is unaffected today, but the sim result that justifies the gains depends on it.
2. **Gains untuned.** Kp 0.8 / Ki 0.05 / Kd 0.15 are called starting-point gains in the MATLAB. The sim has no servo lag, no rate limit, no sensor noise, no loop-rate effect; Ethan's winter plan adds these and retunes. Expect the C values to change.
3. **Telemetry sign-off and owners.** packet_spec.md names sign-off owners who are no longer on the project, and its open questions are addressed to them. Comms (with software) should take over the sign-off and the open questions. [STALE?]
4. **Radio module.** Christie's docs treat the LoRa module as unconfirmed (240 byte placeholder, 5 Hz placeholder). The main repo ownership.md says RYLR998. Confirm the part, its max payload, airtime and settings, and update config.h and the packet spec.
5. **Pyro channel.** ownership.md says the flight computer PCB includes a pyro channel and firmware owns pyro control. The Nov handoff says recovery is by motor ejection, not a flight-computer pyro channel (decided Nov 9). Unresolved.
6. **Thrust numbers.** Burn time 2.0 s vs 2.04 s; average thrust 61 N (handoff) vs 55 N (Onshape handoff) vs 55.3 N (pid_thrust_summary.csv OpenRocket curve). Config.h says motor gives about 6-7 g. Check: 1.15 kg loaded, average thrust 55-61 N gives about 4.9-5.4 g, peak 81 N gives about 7.2 g. A launch threshold of 3.0 g is still comfortably below the average, but update the comment.
7. **Burnout threshold.** BURNOUT_ACCEL_THRESHOLD_G is 0.0 g with the note "revisit once we have real IMU data". Thrust tail-off and IMU noise could trip it early or late; real motor data is needed.
8. **Replay data.** Christie's tests/data/openrocket_flight.csv matches the main repo's older software_or_data.csv, not software_or_data_updated.csv; the file header says "(Up to date)" but the contents differ from the updated file. Her tests/data/kf_vectors.csv differs from the main repo's simulation/sensor_fusion/kf_vectors.csv (the main repo's is newer and has attitude columns). Re-sync.
9. **Kalman lag.** In the flight replay test the C filter crosses zero velocity at 8.79 s while OpenRocket apogee is 7.64 s. Even on noise-free data this is a 1.15 s lag. Understand whether it is the filter tuning, the test method, or the data before trusting the apogee detection (the state machine uses altitude drop below running max, not velocity, so this may not affect apogee detection, but check).
10. **Old docs.** Christie's docs/ folders contain placeholder files named ".pdf" and similar. Her README layout table assigns owners by role names. Her Simulation/ folder holds the 3 in era .ork and PID sim.
11. **Ejection timing sanity.** Burnout at about 2.04 s plus the 6 s delay gives ejection at about 8.04 s (OpenRocket) vs apogee about 7.64 s. That is 0.4 s after apogee in the sim. It is the Recovery and Simulations call, but software should not assume any firmware-controlled deployment.

---

## 10. Software lead scope

From ownership.md (main repo), lightly shortened [SEEN]:

- **Flight firmware and state machine.** C99 on the STM32F405: sensor drivers, the state machine with debouncing, PID, servo output, pyro control (see item 14 above). Winter: state machine and PID passing desktop tests against the MATLAB vectors, drivers on a dev board. Spring: run on the real flight computer, add HIL tests, handle sensor loss and bad data. Summer: freeze firmware, review flight configuration.
- **Ground station software.** Python app: decode, plot, log, replay. Winter: packet spec locked with comms. Spring: live plots with the real dongle. Summer: pad-ready screen and a go/no-go health display, fast post-flight export.
- **Test, CI and data logging.** Unit tests, GitHub Actions, onboard flash logging, post-flight analysis. Winter: CI on every push. Spring: regression tests on logged and simulated flights, stable log format. Summer: pre-flight self-test, analysis scripts ready.
- Every lead: weekly sync with your subsystem owners, a short written status, attend the weekly leads sync, 10 to 15 hours per week, flag slips early, onboard new members, review interfaces that touch yours. Works with: electrical, comms, simulations.
- Decision rights: technical choices in a subsystem belong to its lead. Anything that changes arming or flight-critical logic goes to the project lead in writing first.
- Meetings (planned for winter 2027, not final; depends on everyone's availability): a TVR all hands meeting on Fridays in room INV012, with a weekly leads sync held before it. Leads are preferred at both. Reason: every subsystem depends on the others and the project is in the design phase, so teams can ask each other questions in the room.

Interfaces you will need from others:
- Ethan: sensor and servo pinout, attitude estimator spec and test vectors, power and arming design, loop rate.
- Mechanical: gimbal sign convention, servo and linkage geometry, deg-to-servo mapping, real pivot location.
- Comms: radio part, settings, packet format sign-off. (The Comms and Software lead seats are still open.)
- Cris: master interface list, safety and launch rules.

---

## 11. Open items and next steps

Open items: attitude estimator in C; failsafes; gimbal sign and servo mapping; STM32 hardware layer and main loop; flash logging; HIL harness; merge repos; fix CI; radio part and packet sign-off; pyro question; recruit comms lead; Kalman lag review; re-sync test data.

Next three actions:
1. Agree repo layout and merge Christie's software into the main repo, with CI running the tests.
2. Get Ethan's attitude estimator spec, loop rate and pinout, and mechanical's sign convention and servo mapping, in writing.
3. Draft the failsafe design (watchdog, attitude abort, arming, sensor-loss behavior) for review, then bring up the board with IMU and servo output.

Blocks launch by summer 2027 if not done: attitude estimator, STM32 firmware and drivers, failsafes, flash logging, HIL tests, an agreed arming procedure.
