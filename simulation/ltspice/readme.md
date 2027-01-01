# ltspice sims

analog and power sims for the flight computer and power board. the rule: simulate the analog and power parts here, test the digital parts (stm32, imu, radio) on the bench.

this is a scope list, not finished sims. pick one, build it yourself, and open a pr with the `.asc` file and a short note on what you found.

## how to use this folder

- one subfolder per sim, named something such as `01_servo_buck_load_step/`. put the `.asc`, any vendor model files, and a `notes.md` (assumptions, result, pass or fail) in it.
- use the regulator vendor's own spice model (ti and adi publish ltspice or pspice models). check with power which buck is actually on the board before building anything from scratch.
- numbers below are design values, not measurements. servo currents are estimated (no published spec for the 1109mg). change them here if power updates the budget.
- if a sim changes a part value on the board (caps, fuse, fet), tell power systems team so `hardware/power/` gets updated too.

## shared inputs

| item | value | source |
| --- | --- | --- |
| servo rail | 6 v buck, 3 a | power budget |
| bulk cap | 1000 uf, 16 v | power advice |
| servo (placeholder) | 1109mg, 0.3 a running, about 1.0 a stall each (estimated) | servo reference |
| servo count | 2 (tvc pitch + yaw) | gimbal |
| 3.3 v rail | from its own buck, fed in parallel with the 6 v buck from the protected battery line | power |
| pyro | e-match, about 1-2 a for tens of ms | recovery |
| battery | lipo, cell count and internal resistance tbd | power |

## sims, in priority order

| # | sim | question it answers | pass idea | owner |
| --- | --- | --- | --- | --- |
| 1 | 6 v servo buck under load steps | step both servos 0.3 a to 1.0 a (and a worst case at stall). how far does the 6 v rail droop, does it ring, is 1000 uf plus the output caps enough? | 6 v rail stays inside the servo spec during the step; no sustained oscillation; buck never hits current limit | tbd |
| 2 | 3.3 v rail brownout from servo spikes | when servos spike, does the battery line sag enough to pull the 3.3 v rail (stm32, imu) below spec? this is the failure that resets the flight computer mid-burn. | 3.3 v stays above the stm32 and imu minimum (check datasheets) with margin, including battery internal resistance and wire resistance | tbd |
| 3 | pyro channel | mosfet gate drive, current into the e-match for tens of ms, battery sag while firing. also: is the continuity-sense current far below the e-match no-fire current? | enough current to fire reliably; continuity current well under no-fire (get the e-match datasheet); battery sag does not brown out the mcu | tbd |
| 4 | battery input protection | reverse polarity protection (ideal diode or p-fet) and inrush at connect, with the fuse | no damage with reversed battery; inrush under fuse and connector limits; low drop at full load | tbd |
| 5 | battery voltage divider and adc filter | rc time constant, loading, adc source impedance vs the stm32 adc spec | reading settles in the needed time; divider draw is small; full scale stays under the adc max | tbd |
| 6 (optional) | servo pwm line ringing | ringing or overshoot on the pwm wire to the servo | clean edges at the servo pin, no false triggers | tbd |
| 7 (optional) | radio supply decoupling | does a rylr998 tx burst dip its supply or the shared rail? | rail dip small enough not to upset the mcu or imu | tbd |

## order of work

1 and 2 first, they share a model (battery, buck, servo load) so build one and reuse it. 3 next, since it affects recovery safety. the rest can wait.

## not worth simulating here

stm32, imu, and radio logic. use the bench and hil tests for those.
