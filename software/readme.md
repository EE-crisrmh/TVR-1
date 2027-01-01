# software

- Flight firmware (stm32f405, c99): state machine, sensor drivers, pid controller, servo output
- Ground station software (python): packet decoding, live plots, logging
- `tests/`: unit tests. The pid port is checked against `simulation/Gimbal_Control/test_vectors/pid_test_vectors.csv`.

Columns of `pid_test_vectors.csv`: time (s), pitch error (deg), yaw error (deg), pitch deflection out (deg), yaw deflection out (deg).

## what is here

| folder | what is in it |
| --- | --- |
| `firmware/include/`, `firmware/src/` | flight state machine, gimbal pid + cone limit, tvc (pid in boost only), altitude kalman filter, telemetry encoder. `config.h` holds every threshold, gain and limit. |
| `ground/` | python ground station: decoder, drop counting, csv logging, replay, live dashboard |
| `tests/` | c unit tests (unity, vendored in `tests/unity/`), flight replays, matlab match tests, `tests/data/` for software-owned test vectors |
| `tests/tools/` | `make_sample_log.c`, builds the ground station's sample log with the real c code |

All of it is host-built and host-tested (laptop or ci). Nothing runs on the stm32 yet: no sensor drivers, servo output, flash logging or main loop. The c code is plain c99 with no malloc, os calls or hal, so a hardware layer can call it unchanged.

## build and test

Needs a c compiler (`clang` on macos, `gcc` on linux), `make`, and python 3.9+. Run from this folder (`software/`):

```bash
make test          # build and run all c tests into build/
make clean
make sample-log    # rebuild ground/tests/data/sample_flight_raw.csv (ci fails if it is out of date)
```

The c tests read the matlab and openrocket data straight from `../simulation/` (pid vectors, both airframe flights), so there is one copy of each.

Python tests (first time: make a virtual environment):

```bash
cd ground
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python -m pytest
```

Ci (`.github/workflows/ci.yml`) runs `make test`, the sample-log check and pytest on every push to `main` and every pull request.

## ground station

From `software/ground/` with the virtual environment active:

```bash
python -m ground_station --replay tests/data/sample_flight_raw.csv            # play back a recorded log
python -m ground_station --replay tests/data/sample_flight_raw.csv --speed 4  # ...4x faster
python -m ground_station --port /dev/tty.usbserial-XXXX                       # the real dongle
python -m ground_station --replay tests/data/sample_flight_raw.csv --fast --no-plot  # no window, just print
```

It opens a live dashboard: altitude vs time with max altitude and state changes marked, signal strength (rssi), and a panel with the flight state, a warning after 1 s with no data, and the key numbers. It also prints each valid packet and writes `logs/telemetry_<time>.csv`. With `--port` it also writes `logs/raw_<time>.csv`, a copy of every line from the dongle that `--replay` can play back. At the end it prints how many packets were received, dropped (by reason) and missed.

## placeholders

Values not confirmed yet are in `firmware/include/config.h`, marked `TODO(placeholder)`:

```bash
grep -rn "TODO(placeholder)" firmware/
```

None may remain before flight. The telemetry format is in `docs/packet_spec.md` (draft, not signed off).
