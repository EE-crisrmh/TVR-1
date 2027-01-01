# tvr-1
![motor](https://img.shields.io/badge/motor-aerotech%20h123w%20(proposed)-blue)
![mcu](https://img.shields.io/badge/mcu-stm32f405-3949ab)
![gimbal](https://img.shields.io/badge/gimbal-5%20deg%20tvc-2e7d32)
![airframe](https://img.shields.io/badge/airframe-4%20in%20fiberglass-555)
![launch](https://img.shields.io/badge/launch-summer%202027-e07b39)
![status](https://img.shields.io/badge/status-in%20design-e07b39)
![open source](https://img.shields.io/badge/open%20source-yes-brightgreen)
![target launch](https://img.shields.io/badge/target%20launch-aug%2028%202027-orange)

tvr-1 is a student-built, thrust-vector-controlled (tvc) model rocket with its own custom flight computer. This page explains what it is, how it started, where it is going and how the pieces fit. Who is responsible for what is in [ownership.md](ownership.md).
<img width="1327" height="379" alt="Screenshot 2026-12-26 at 4 05 20 AM" src="https://github.com/user-attachments/assets/24bbcab2-f593-4fdb-8559-0540590daded" />

## what it is

Most model rockets steer with fins. tvr-1 steers by tilting its motor a few degrees (the "gimbal") to keep itself pointed straight up. A small computer on board reads its sensors, works out which way the rocket is leaning, and moves two servos to correct it many times a second. The team designs and builds every part of this itself: the airframe, the gimbal, the circuit boards, the radio link, the flight software and the ground station.
<img width="905" height="630" alt="Screenshot 2026-12-03 at 3 09 25 AM" src="https://github.com/user-attachments/assets/dae7a642-8e80-4235-b5e4-2112e9984d85" />


**mission:** launch it, recover it, and prove that a student team can build every system safely and properly.

**what comes next:** tvr-2 will aim to land by itself, and later vehicles build on what each rocket teaches us.

## where it stands
System Block Diagram: https://lucid.app/lucidchart/c5fceda5-199f-47d2-8c12-55605863d16a/edit?invitationId=inv_cd6ddcad-3733-4eb0-9b68-ec15f5e4ab42

- Airframe: 4 in fiberglass tube, about 101 cm long.
- Motor: AeroTech H123W is the proposed motor. The original G61W-6 is too weak for the current loaded mass (about 2.0 kg in OpenRocket v1.2) and its 6 s minimum delay is too long. The motor is not final until the recovery and simulation teams sign off.
- Simulated flight: OpenRocket v1.2 is built from the CAD geometry with placeholder masses, so treat its numbers as rough. It shows about 0.74 calibers of stability, which is under the 1.0 we want, so mass and geometry are being adjusted. The earlier v1.1 numbers (about 266 m, 1.29 calibers) are superseded.
- Control: the two-axis PID controller is the baseline. An LQR controller and an error-state kalman filter (ESKF) with a hardware-in-the-loop (HIL) setup have been added beside it in simulation (MATLAB) before anything goes into the firmware.
- Hardware: the kicad + github workflow landed on Dec 30 (see `hardware/`). Each board has one owner, and changes go through a pull request with ERC/DRC checks and review before fab.
- Mechanical: a first-draft full-vehicle CAD with a two-axis gimbal is in onshape, and the mechanical team is detailing the gimbal, avionics bay and ejection boot.
- Launch site: most likely WAC, in summer 2027. This is not confirmed yet.
- Design phase: simulations, schematics and CAD are in progress.

## how it started

tvr-1 began in September 2026 as an independent project by Project Lead Cris R. Martinez Hernandez ([@EE-crisrmh](https://github.com/EE-crisrmh)), an electrical engineering student at UW Bothell. He recruited students from electrical, mechanical and software backgrounds with the goal of turning this independent project into a bigger organization, the team is still growing. 

## joining Proxima Rocketry

In winter quarter 2027 (start of January), tvr-1 joined Proxima Rocketry, the rocketry club at UW Bothell, as its flagship project. The two keep their own leadership: Proxima's officers keep running the club and its beginner-friendly events, and tvr-1 gets a seat on Proxima's executive board plus its own team leads. The new structure will be written into Proxima's updated constitution. If you are joining through Proxima or just want to build a rocket, you are welcome on tvr-1!

## timeline

| when | what happens |
| --- | --- |
| fall 2026 (done) | finish the 4 in redesign, update the simulations, finish schematics, set up the team |
| winter 2027 | join Proxima, lock the design (motor pick included), order the first circuit boards, critical design review near the end of the quarter |
| spring 2027 | build and bench-test each part on its own, integration review |
| summer 2027 | put it all together, test the whole system, flight readiness review, launch in mid-summer |
| after launch | recover, study the data, write up what we learned, start planning tvr-2 |

Dates are a plan and may move. Safety comes before schedule.

## the subsystems

| subsystem | what it does |
| --- | --- |
| flight computer pcb | the main circuit board: processor, motion sensors and altitude sensor |
| power and battery | battery, voltage regulation, arming switch and wiring |
| rocket radio link | sends data from the rocket to the ground |
| ground station hardware | the radio dongle and antenna that receive the data |
| flight firmware | the code on the rocket that tracks the flight phase and steers the motor |
| ground station software | the program that shows and records live data on a laptop |
| test and data logging | automated tests, and a record of every flight for later study |
| airframe and structure | the body tube, fins, nose and motor mount |
| tvc gimbal | the mechanism that tilts the motor |
| electronics bay | the compartment that holds and protects the electronics |
| recovery hardware | parachute, cords and the ejection system |
| flight and control simulation | predicts the flight and tunes the PID controller |
| sensor fusion | combines sensor readings into a reliable estimate of position and tilt |
| recovery simulation | predicts the descent and where the rocket will land |
<p align="center">
  <img width="623" height="534" alt="Screenshot 2027-01-01 at 1 41 19 AM" src="https://github.com/user-attachments/assets/265d8e61-4c5f-4266-88dc-5db6b881ea00" />
</p>

## repository layout

| folder | what is in it |
| --- | --- |
| `hardware/` | kicad projects, bill of materials, gerbers, assembly files |
| `mechanical/` | cad, calculations, drawings |
| `simulation/` | openrocket models, matlab control sims (pid, lqr, nonlinear), sensor fusion and recovery (see [simulation/readme.md](simulation/readme.md)) |
| `software/` | flight firmware, ground station software and tests |
| `winter27/` | design plan, fall 26 report and lead handoff docs |

## contributing

See [contributing.md](contributing.md). New to the team? Say hi in the team Discord and ask a lead where to start.

## safety

This is a model rocket project. Build, test and launch only under the rules of the launch site and with a designated safety owner present.

## latest simulated flight

openrocket v1.2 altitude and vertical velocity for both candidate motors. masses are placeholders, so treat the numbers as rough. this image is redrawn automatically from `simulation/openrocket/Motor_Compare_*.csv` by `scripts/plot_flight_profile.py` whenever those files change on `main`.

![simulated flight profile](simulation/openrocket/flight_profile.png)

## license

tvr-1 uses a different license for each kind of work. the license in a folder covers everything inside it, and a license file in a subfolder wins over the one above it.

| what | where | license |
| --- | --- | --- |
| software, firmware, simulations and everything not listed below | root [LICENSE](LICENSE) (`software/`, `simulation/`, `.github/`) | [mit](LICENSE) |
| hardware: kicad projects, bom, gerbers, assembly files | [hardware/LICENSE](hardware/LICENSE) | [cern-ohl-p v2](https://ohwr.org/cern_ohl_p_v2.txt) (permissive) |
| mechanical: cad, drawings, calculations | [mechanical/LICENSE](mechanical/LICENSE) | [cern-ohl-p v2](https://ohwr.org/cern_ohl_p_v2.txt) (permissive) |
| documents, reports and images: `winter27/` and the written docs | [winter27/LICENSE](winter27/LICENSE) | [cc by 4.0](https://creativecommons.org/licenses/by/4.0/) |

in short, you can use, modify and build on any of it, including for your own projects, as long as you keep the license and credit tvr-1. this is a student project with no warranty, and nothing here is certified flight hardware. rocketry is dangerous, so use anything from this repo at your own risk and follow the rules of your launch site.
