# 0003 arming: screw switch plus mosfet servo-rail lockout

- status: decided
- date: 2027-01-01
- owner: electrical lead

## decision

a bought screw switch (mrs-ss1, rated 5 a at 12 v) is the arming switch. it drives a mosfet that locks out the servo rail, so the servos are unpowered until the rocket is armed.

## why

- the rocket must be safe if the controller does nothing or does the wrong thing. with the servo rail locked out, the gimbal cannot move while the rocket is being handled on the pad.
- a bought switch is simpler and more reliable than a custom one, and can be reached through the airframe.

## other options considered

- switching the whole battery line with a mechanical switch. the mrs-ss1 is rated for the current, but the lockout keeps the flight computer alive for logging.

## open questions

- the mosfet part and its gate drive have not been chosen.
- pad wait is set to 60 min for margin, and the battery has to last that long armed.
- pyro (ejection backup) arming is undecided and has to be treated separately, as black powder is involved.

## what else this affects

the power budget, the wiring harness, the airframe hole for the switch, and the pad procedure.
