# 0001 motor: aerotech h123w as the candidate

- status: proposed (not final)
- date: 2026-12-28
- owner: simulations lead, with the recovery team

## decision

the team is planning around the aerotech h123w in place of the original g61w-6. it is a candidate only. the motor is final when the recovery and simulation teams sign off.

## why

- openrocket v1.2 (placeholder masses) gives about 2.0 kg loaded mass. the g61w is too weak for that, with an apogee of about 105 m in the sim.
- the g61w-6 has a 6 s minimum delay, which is longer than the roughly 3.5 s optimum for this flight, so the ejection charge would fire late in the descent.
- the same sim with the h123w-8 gives an apogee of about 386 m and a peak velocity of about 85 m/s (see the plot at the bottom of the readme). these numbers will move when real masses go in.
- a loaded mass over 1500 g makes this a high power rocket, which needs a certified flyer.

## other options considered

- stay on the g61w: recovery and the mechanical team would prefer a g first, built to also handle an h. the weak thrust-to-weight at 2.0 kg is the problem.

## open questions

- the h123w delay: the sim uses the -8. the delay option needs to be matched to the apogee time once masses are real.
- the parachute: a 24 in chute is rated for about 1 kg and larger chutes may not pack into a 4 in tube. recovery has to confirm a chute that works at the final mass.
- servos need to be picked again for this motor. the 1109mg is a placeholder.
- the motor is not settled in discord yet.

## what else this affects

recovery sizing and deployment timing, servo torque, gimbal geometry, rail exit speed and the rail length (ask the launch site), the mass budget, and the certification needed to fly it.
