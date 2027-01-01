# tvr-1 mechanical lead handoff (winter 2027)

Seat: Lead Mechanical and Recovery Engineer.

How to read the labels:
- [DOC] = stated in a project doc (ownership.md, handoff docs, wiki, Discord), not re-checked.
- [ESTIMATE] = a calculation with assumptions stated. Check it with a hand calc, CAD or a weigh-in.
- [GUESS] = a proposal, not a team decision. Change it freely.
- [OPEN] = nobody has decided yet.

This is your area, start to finish. This doc tells you what exists, what is still open and what the rest of the project will be looking to you for. How you plan the work and run your team is up to you.

---

## 1. What you own

The physical vehicle and its recovery system. Five pieces.

**A. Airframe.** The 4 in fiberglass tube, nose cone, fins, centering rings, couplers, the rail buttons, and the joints and fasteners that hold it together. Fins are lower priority than the rest, because the vehicle can be stable with simple fins while the gimbal is built first.

**B. Gimbal and servo mounts.** The 2-axis gimbal (motor mount in a pitch ring, ring on yaw pins in a fixed ring bonded into the tube), the servo bodies and mounts, the pushrods and the mechanical stops at 5 degrees.

**C. Internals.** The avionics bay (flight computer, battery, radio, antenna space), the gas bulkhead, the ejection gas boot between the motor mount and the bulkhead, and the recovery attachment points (u-bolt, shock cord mount).

**D. Recovery.** The chute, shock cord and attachments, the ejection charge sizing, and the ground test of ejection before flight. Motor ejection is the primary deployment and the flight computer pyro channel is a backup [DOC]. The charge is black powder, so this follows NAR safety code with a supervised procedure. Cris is the safety check on it.

**E. CAD and the mass budget.** The Onshape vehicle model, and the one mass and CG table that everyone else's sims use. Every other team designs against your numbers, so keeping them current is a big part of this seat.

Who you will work with most: electrical (servo choice, board sizes, wiring), simulation and controls (mass, CG, inertia, pivot arm, gimbal limits), comms (antenna position), the software lead (anything that changes what the firmware must do) and Cris (safety, systems constraints, launch site rules).

One scope note: recovery and mechanical are one seat, so the boot, bulkhead, charge, chute and ground test all sit with you and fit together. That is a lot for one lead, which is why the four sub-teams in section 3 matter: pick a point person for each early.

---

## 2. Time commitment

About 10 to 12 hours a week for winter, including meetings. This was agreed with Cris.

| Item | Hours |
| --- | --- |
| TVR all-hands (7 planned this quarter) and the bi-weekly 30 min lead sync | about 2.5 per week, averaged |
| Your own work and delegation | about 7.5 to 9.5 per week |

[GUESS] One way to spend the 7.5 to 9.5: about 1 hour on planning, delegating and the short weekly status, and about 6.5 to 8.5 hours of technical work (CAD review, mass budget, design decisions). Mechanical work is hands-on and print and build time adds up, so delegating the printing, part prep and test fixtures early will help. The heavy build weeks come in spring.

Things every lead does [DOC]: a weekly sync with your team, a short written status to Cris, review the interfaces of other teams that touch yours before each gate, flag slips early, give each new member a first task, keep files in the repo.

If a week gets too heavy, a quick heads-up in the lead channel is all that is needed.

---

## 3. Your team

You decide how big the team is and how to split the work. Cris is happy with anything from one engineer to ten, as long as the work is delegated in a way that works. More people will likely join at the winter club fair, so you can grow the team as you find work for them.

- Team members are Mechanical Engineers. Cris will share the current list. The Members database in Notion is where roles are tracked.
- Some people are already working on mechanical pieces over break (servo mounts and gimbal, avionics bay, gas boot and bulkhead). They are a ready-made starting team. Cris will share who.
- Any member of the project can work on any subsystem. You are accountable for the schedule and the result.
- The mechanical team is led by one lead (you) and has four sub-teams in Notion and Discord, each with its own engineers. You lead all of them:
  - Gimbal team: TVC Mechanism Engineers (the 5 degree gimbal, servo mounts and linkage).
  - Structures team: Airframe and Structures Engineers (fiberglass body, fins, bulkhead, avionics bay layout).
  - Propulsion team: Propulsion Integration Engineers (motor mount and the motor, G61W today, possibly an H).
  - Recovery systems team: Recovery Systems Engineers (parachute, descent and drift analysis).
- Some people sit on more than one team (for example gimbal and structures, or gimbal and recovery). That is fine and helps the interfaces between them. Cris will share the current list.
- [GUESS] You may not need a separate sub-lead for each. One option is to give each sub-team a point person for the weekly sync, so you hear from four people and not every member. The structure is your call.
- Each new member should get a clear first task in their first week.

Decision rights [DOC]: technical choices in your subsystem are yours. Anything that changes arming, the servo power path or flight-critical logic goes to Cris in writing first. A change that adds mass or moves the CG should be worked out with simulation and Cris, and a change to the electronics bay layout with electrical and comms.

---

## 4. Where things stand (Dec 2026)

[DOC] unless marked.
- Vehicle: 4 in fiberglass, about 101 cm, 38 mm motor mount. The tube dimensions (ID 99.06 mm, OD 102.1 mm, G12) are [ASSUMED], not measured. No tube has been bought.
- Motor: G61W-6 is the motor in the current sims. The team is leaning toward an H motor (H123W is the candidate) but it is not settled. An L2-certified recovery advisor prefers a G first, built to handle an H. The H123W is 152 mm long and 275 g loaded, against 106.7 mm and 194 g for the G61W, so the motor mount and the gimbal change. Design for the longer case, then confirm [OPEN].
- CAD: a first-draft full-vehicle model exists in Onshape, with a 2-axis gimbal assembly (yaw and pitch mates limited to 5 degrees). It was built from guessed dimensions, marked [guess] or [assumed] in the names. It has no interference check, no solid nose cone, and the pushrods are not kinematically linked to the servos. Treat it as a starting sketch to rebuild and check.
- Gimbal: 38.1 mm motor in a 38.7 mm bore (0.3 mm clearance per side), pushrod lever arm 67 mm, about 122 g printed PETG without servos and hardware. The pivot is 75 mm above the aft end and 935 mm from the nose tip in the CAD.
- Servo: not chosen [OPEN]. The JX PDI-1109MG (about 10 g) is a placeholder, and the servo will be re-picked for the H motor. The servo pick drives the mount shape, so it is one of your first decisions, together with electrical.
- Ejection gas boot: the first design doc exists. Its claim of 200 to 600 N at 10 to 15 psi does not fit a 38 mm boot [ESTIMATE]: a 38 mm circle is 1134 mm^2, so 10 to 15 psi (69 to 103 kPa) gives about 78 to 117 N. To get 200 N at 69 kPa you need about 2900 mm^2 (61 mm diameter), and 600 N at 103 kPa needs about 5800 mm^2 (86 mm diameter). Either the pressure, the force or the boot size needs to change, and the design review needs the answer.
- Mass: the old model's 1150 g is not realistic [ESTIMATE]. The OpenRocket v1.2 model built from the CAD gives about 2027 g loaded, with placeholder masses for the tube, fins and recovery gear. Those masses are waiting on you.
- Stability: v1.2 shows about 0.74 cal, which is under the common 1.0 minimum. Fixing this is a vehicle-level job with simulation, and your mass and fin choices are the main levers.
- Weight class: over 1500 g total counts as high power under NAR, so the flyer needs a certification that allows it. Cris will confirm who the certified flyer is [OPEN].

---

## 5. Things to settle first

1. **Real masses.** Weigh or calculate every part and give simulation one table: tube, nose, fins, rings, gimbal, servos, bay, bulkhead, boot, hardware. This unblocks stability, the pivot arm, the delay choice and the chute size. The last hand estimate was 1.85 to 2.2 kg loaded [ESTIMATE].
2. **Stability margin.** Choose fin size and count, and where the ballast goes, so the vehicle has a margin with an active controller and with a controller that does nothing. Work it out in OpenRocket with simulation. Target margin: [GUESS] at least 1.5 cal at launch, but agree it with simulation and Cris.
3. **Pivot and gimbal geometry.** The control sims assumed a pivot arm of 0.439 m from the CG. The CAD gives about 0.36 m (935 mm minus a 571 mm CG), which is about 17 percent less control torque [ESTIMATE]. Confirm the pivot height in CAD, because two different references (from the motor mount aft end and from the vehicle aft end) were used in posts.
4. **Motor and case length.** Wait for the motor decision, or design the mount for the H case and check the G fits.
5. **Servo and linkage.** Pick the servo with electrical. Torque at 5 degrees, speed (the sims assume up to 300 deg/s), slop in the linkage and current draw all matter.
6. **Gas boot size and force.** See section 4.
7. **Airframe material and purchase.** Measure a real tube. Order lead time matters for spring.
8. **Rail buttons and rail.** Rail length and type depend on the launch site (likely WAC, details in spring) [OPEN]. Rail exit speed goes to simulation.
9. **Thermal.** Printed PETG near the hot aft end softens. Decide what is metal, what is printed and what gets a heat shield.

---

## 6. Technical notes

These are starting points to check, not decisions.

- Failed controller: the vehicle must be safe if TVC does nothing or does the wrong thing [DOC]. For mechanical that means: the gimbal rests centered and the stops hold it within 5 degrees, so even a servo driven hard to one side cannot turn the thrust far. Show the worst case in the design review.
- Loads. Thrust goes through the motor mount, the gimbal pins and the pushrods into the tube. Check pin shear and bearing, pushrod buckling, the ring bond to the tube, and the boot and bulkhead under ejection pressure. Ejection puts a pressure load on the bulkhead and a shock load on the recovery attachment.
- Recovery loads. Use the real mass. The shortlisted 24 in chute is rated for about 1 kg and the vehicle is likely heavier, so the chute size is open. The chute, the shock cord and the attachments all depend on your mass. Landing energy is 0.5 x m x v^2, so check descent rate, landing energy, drift and the deployment time against the motor delay each time the mass changes.
- Airtight gas path. Ejection gas has to go forward and not into the avionics bay. The boot and bulkhead seal is the key feature. Test it with air first.
- Electronics bay. The flight computer board is about 50 x 80 mm and may grow if electrical makes its own buck boards. The antenna needs about 20 x 20 x 5 mm away from carbon, metal, LiPo and servo wires. Leave access for the arming switch and the charging port.
- LiPo safety. The battery needs a mount that keeps it from moving under launch and landing loads and does not let it get crushed. Charge in a bag, supervised.
- Manufacturing. Most parts will be 3D printed or cut from stock. Print orientation affects strength, so note it on the drawing.
- Units and models. Keep one CAD source of truth. Tag guessed dimensions in the part name until they are checked.

---

## 7. Winter plan

Dates are a plan, not a promise. Change them and tell Cris.

**Over break (light, already started):** the CAD team is refining the gimbal, servo mounts, avionics bay and boot in the CAD.

**Weeks 1 to 2 (first in-person meeting Jan 15):**
- Meet your team, split the work, post a short plan.
- Deliverable 1: a mass and CG table with every part tagged as measured, calculated or guessed.
- Pick the servo with electrical and confirm the motor case length.
- Start the recovery plan: chute size for the real mass, ejection charge sizing, and a ground test plan for Cris to review.

**Weeks 3 to 5:**
- Rebuild or clean up the CAD: tube, nose, fins, rings, gimbal, bay and bulkhead, with an interference check.
- Give simulation the mass, CG and inertia, and the pivot position.
- Fix the gas boot size and force question.
- Choose the airframe supplier and order the tube. Send the parts list, suppliers and prices to the BAM team, who track costs.

**Weeks 6 to 8:**
- Print a first gimbal and test it on the bench with the chosen servos, with and without a load.
- Bulkhead and boot air leak test.
- Weigh real parts and update the mass table.
- Recovery: choose the chute and shock cord for the real mass, size the ejection charge, and write the ground test plan for Cris to review.

**Weeks 9 to 10:**
- Design review input: mass budget, CG and stability margin, loads calculations, gimbal test results and what mechanical needs from other teams.
- CDR is proposed for the first week of March, with outside engineers on the panel. Plan a short mechanical package for it.
- Design freeze is end of March, and every lead signs the design review.
- Write the spring plan: airframe build, gimbal with servos in the airframe, and the fit check of the electronics bay.

Spring and summer preview [DOC]: build the airframe, gimbal and flight computer, run bench and hardware-in-the-loop tests, ground-test recovery, then launch.

---

## 8. Tests with pass or fail criteria

Numbers marked * are starting proposals and need real data before they are final. Run every test with the motor absent and nothing ignitable on the bench. The ejection charge is black powder, so any test that uses it follows NAR safety code, has a supervisor and is agreed with Cris first.

| # | Test | Pass |
| --- | --- | --- |
| M1 | Weigh every part and the assembled vehicle | Measured total within 5 percent* of the table, and CG within 1 cm* of the predicted CG |
| M2 | Gimbal range of motion, servos moving slowly, no load | Reaches plus and minus 5 degrees on both axes without binding, and the stops hold |
| M3 | Gimbal bench test with the real servos and firmware | Tracks commands within 0.5 degrees* and no visible slop beyond the tolerance, with a dummy motor mass |
| M4 | Gimbal step response | Meets the rate the sims assume (for example 300 deg/s*) or the sim is changed to match |
| M5 | Gas boot and bulkhead air leak test | Holds the design pressure* with a leak rate that keeps avionics bay pressure near ambient |
| M6 | Recovery attachment pull test | Holds at least 10 times* the estimated ejection and opening load, with margin agreed with Cris |
| M7 | Avionics bay fit check | Board, battery, radio and antenna fit with wiring and the connectors reachable, and nothing touches the battery |
| M8 | Motor retention and thermal check | Motor stays put at a load above the thrust*, and printed parts near the aft end stay below the PETG softening temperature* in a hot-case estimate |
| M9 | Assembly test | Someone else assembles and disassembles the vehicle from written steps in about 30 minutes* |
| M10 | Ejection ground test plan and dry run (no charge) | Written plan reviewed by Cris before any charge is fired, and shock cord, chute and attachments survive a hand-deployed pack and pull |

---

## 9. Interfaces

What you will want from others:
- Simulation and controls: the pivot arm they assume, the gimbal rate and angle they need, and the inertia they want, so you can check the design against it.
- Electrical: servo choice and current, board size and mounting holes, connectors, and the arming switch location.
- Comms: antenna size and position, and any cutout in the airframe.
- Software: anything in the firmware that depends on the physical layout, such as the axis directions of the IMU and the gimbal.
- Cris: safety rules, launch site limits, the motor decision and the certified flyer.

What they will want from you:
- A current mass, CG and inertia table, for simulation.
- The gimbal geometry (pivot position, lever arm, stops, slop), for the controls team.
- The bay layout and mounting holes, for electrical and comms.
- Loads and attachment points, for your own recovery work and for the design review.
- The CAD model with a version date, for everyone.
- Parts list and costs, for the BAM team.

---

## 10. Next three actions

1. Build the mass and CG table (every part tagged measured, calculated or guessed) and hand it to simulation. Bring it to the first lead sync.
2. Pick the servo with electrical and confirm the motor case length, then lock the gimbal geometry.
3. Write a first recovery plan (chute size for the real mass, charge sizing, ground test) for Cris to review, and post your winter plan in the lead channel.

Checked: the boot force arithmetic and the pivot arm difference, which are my own calculations from the stated numbers. Not checked: the Onshape model itself, any tube or motor dimension against a supplier drawing, the H123W fit in the gimbal, and the current team list.
