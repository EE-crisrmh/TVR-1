# tvr-1 comms lead handoff (winter 2027)

Seat: Lead Telemetry and RF Link Engineer.

How to read the labels:
- [DOC] = stated in a project doc (ownership.md, software handoff, wiki), not re-checked.
- [ESTIMATE] = a calculation with assumptions stated. Check it against the datasheet or a bench test.
- [GUESS] = a proposal, not a team decision. Change it freely.
- [OPEN] = nobody has decided yet.

This is your area, start to finish. This doc tells you what exists, what is still open and what the rest of the project will be looking to you for. How you plan the work and run your team is up to you.

---

## 1. What you own

Two subsystems, from ownership.md [DOC].

**A. Rocket radio link.** Everything on the rocket side of the air gap.
- The RYLR998 LoRa module on the rocket and its UART connection to the flight computer.
- Antenna type and antenna placement inside the airframe.
- Data rate, radio settings and the airtime budget.
- The range test plan and the range tests.

**B. Ground station hardware.** Everything on the laptop side of the air gap.
- The ground dongle (RYLR998 plus USB-UART, or something better).
- The ground antenna and the field kit: what gets carried to the launch site, how it is powered, how it is set up on the pad table.
- The serial link into the ground station software. The software team builds the app. You and they agree on the interface.

You also co-sign the telemetry packet spec with the software lead (section 5).

Who you will work with most: the software lead (packet format, rates, ground app), electrical (flight computer pinout, power budget, the comms board), mechanical (antenna position and electronics bay space) and Cris (safety, launch site rules).

One scope question to settle early [OPEN]: does TVR-1 carry a separate GPS tracker for recovery? ownership.md lists it as "to confirm". If yes, it fits naturally in comms. Decide with Cris by the end of January.

---

## 2. Time commitment

About 8 hours a week for winter, including meetings. This was agreed with Cris.

| Item | Hours |
| --- | --- |
| TVR all-hands (7 planned this quarter) and the bi-weekly 30 min lead sync | about 2.5 per week, averaged |
| Your own work and delegation | about 5.5 per week |

[GUESS] One way to spend the 5.5: about 1 hour on planning, delegating and the short weekly status, and about 4.5 hours of technical work. With a small team you will probably do most of the technical work yourself at first, and that is fine. Hand off the pieces that do not need your RF judgment first (ground software glue, field kit parts list, test logging scripts).

Things every lead does [DOC]: a weekly sync with your team, a short written status to Cris, review the interfaces of other teams that touch yours before each gate, flag slips early, give each new member a first task, keep files in the repo.

If a week gets too heavy, a quick heads-up in the lead channel is all that is needed.

---

## 3. Your team

You decide how big the team is and how to split the work. Cris is happy with anything from one engineer to ten, as long as the work is delegated in a way that works. More people will likely join at the winter club fair, so you can grow the team as you find work for them.

- Team members are RF Link Engineers. Cris will share the current list. The Members database in Notion is where roles are tracked.
- Any member of the project can work on any subsystem. You are accountable for the schedule and the result.
- [GUESS] Natural pieces of work, if you want a starting point: (1) link and radio settings plus the range test, (2) antenna design and airframe placement, (3) ground station hardware and field kit, (4) telemetry packet spec and test tooling with software. Combine or split these however suits the people you have.
- Each new member should get a clear first task in their first week.

Decision rights [DOC]: technical choices in your subsystem are yours. Anything that changes arming or flight-critical logic goes to Cris in writing first. A change that adds mass, adds a hole in the airframe or changes the electronics bay layout should be worked out with the mechanical lead and Cris.

---

## 4. Where things stand (Dec 2026)

[DOC] unless marked.
- Radio part: RYLR998 (ownership.md). The earlier software docs treated the module as unconfirmed and used placeholder numbers (240 byte payload, 5 Hz). Check every number against the datasheet and give software the final values.
- Telemetry packet spec: DRAFT v1 (docs/packet_spec.md in the older software repo). ASCII packet, 60 characters max, CRC-16/CCITT-FALSE, scaled integers, 5 Hz plus one packet on every state change. The sign-off table lists people who have left the project, so you and the software lead take it over.
- Ground station: a Python app exists (parse and validate packets, count drops by reason, CSV log, replay, live plot of altitude, state and RSSI, no-data warning). It has not been tested with a real LoRa dongle yet. Your dongle is the first real test.
- Comms PCB: the Notion team page mentions a comms PCB with a schematic rev A from mid November. Whether comms gets its own board or the radio sits on the flight computer PCB is [OPEN]. Settle it with Cris and electrical.
- Break testing: you have two RYLR998 modules and are doing breadboard tests over break. Great start. Please keep notes on settings and results (see the first deliverable in section 7).

---

## 5. Things to settle first

1. **Airtime budget versus 5 Hz.** [ESTIMATE] LoRa airtime for a 60 byte payload, explicit header, CRC on, coding rate 4/5, 12 symbol preamble:
   - SF9, 125 kHz: about 390 ms per packet. At 5 Hz there are only 200 ms per packet, so this does not fit.
   - SF7, 125 kHz: about 117 ms per packet. At 5 Hz that is about 58 percent airtime. It fits, but with little room for the extra state change packets.
   - I assumed the RYLR998 default of SF9 and 125 kHz. Check the datasheet and the AT+PARAMETER settings. These numbers have not been checked on hardware, so measure them.
   - Options: a shorter packet, a lower rate (2 Hz is fine for live monitoring, because the onboard flash log is the real record), or faster radio settings. You and the software lead decide the rate together.
2. **Packet spec v2.** Which fields, how often, what happens on a state change. Aim to freeze it with software before design freeze (end of March).
3. **Radio settings.** Frequency band (US 915 MHz ISM, check the module variant), transmit power, spreading factor, bandwidth, address and network ID. Check the US rules for power and any dwell-time limits for your settings [OPEN: not looked up].
4. **Max payload.** 240 bytes is a placeholder in config.h. Confirm it from the datasheet.
5. **GPS tracker scope** (section 1).
6. **Comms PCB plan** (section 4).
7. **Antenna choice.** Whip, helical, wire or PCB antenna. See section 6.

---

## 6. Technical notes for the antenna and the link

These are starting points to check, not decisions.

- The flight is short. Apogee is about 266 m, max speed about 73 m/s, whole flight about 40 s, and pad wait is 30 to 60 minutes with the radio on [DOC]. Raw range is not the hard part for LoRa at a few hundred meters of line of sight. The hard parts are antenna orientation, what sits near the antenna, and the long pad wait.
- Placement. The airframe is fiberglass, which is mostly transparent at 915 MHz. Carbon fiber, metal, the LiPo and servo wiring are not. Keep the antenna away from those, and get its ground plane or counterpoise right.
- Orientation. A vertical whip has a null off its tip. On the pad the rocket points up, and in flight it tilts. Test several orientations on the bench and note the signal strength in each.
- Servo and regulator noise can desensitise a radio. Test with the servos moving and the real firmware running, because a link that works with everything else off proves little.
- Pad-wait power. Give electrical the module's current draw in each mode (receive, idle, transmit) for the power budget. Confirm the radio does not transmit at full power for an hour if it does not need to.
- Ground side. Use a ground antenna with a known gain in a clear position. A laptop and USB cable can hurt the link, so try a short extension cable.
- Safety. Recovery is motor ejection, and the rocket must be safe if TVC does nothing or does the wrong thing [DOC]. Keeping the radio telemetry-downlink only (no commands to the rocket) in v1 is the simplest way to stay inside that. If an uplink is ever wanted, for example to arm, it goes to Cris in writing first.
- Radio rules. Check the power and frequency rules for your module and what the launch site allows [OPEN].
- Battery work follows the LiPo rules in the power notes: charge in a bag, supervised, balance charger, no stall tests on the flight pack.

---

## 7. Winter plan

Dates are a plan, not a promise. Change them and tell Cris.

**Over break (light, already started):** breadboard tests of the two RYLR998 modules. Write down the settings, distance, environment, RSSI, SNR and packet loss. Keep the log in the repo or Notion.

**Weeks 1 to 2 (first in-person meeting Jan 15):**
- Meet your team, split the work, post a short plan.
- Deliverable 1: break test notes and the airtime calculation for the real packet.
- Agree the telemetry rate and packet fields with software.
- Settle the GPS tracker question and the comms PCB plan with Cris.

**Weeks 3 to 5:**
- Freeze radio settings v1. Update the packet spec to v2 with software.
- Choose the antenna type and a first placement. Give mechanical the size and position you need in the electronics bay. Give electrical the pinout and power needs.
- Order what you need. Send the parts list, suppliers and prices to the BAM team, who track costs.

**Weeks 6 to 8:**
- Bench link test with the real ground station software and a ground dongle.
- First range test outside with the rocket-side module in a fiberglass tube or airframe mockup. Record RSSI, SNR and packet loss against distance.
- Ground station field kit parts list and a first assembled kit.

**Weeks 9 to 10:**
- Design review input: link budget, antenna placement, power draw, and what comms needs from other teams.
- Design freeze is end of March, and every lead signs the design review.
- Write the spring plan: an integrated link test with the real flight computer, in the airframe, with servos running.

Spring and summer preview [DOC]: build and test the link on the real hardware, test in the airframe, a pad-ready link check, a range test at the launch site, and post-flight data download.

---

## 8. Tests with pass or fail criteria

Numbers marked * are starting proposals and need real data before they are final. Run every test with the motor absent and nothing ignitable on the bench.

| # | Test | Pass |
| --- | --- | --- |
| C1 | Bench link, ground dongle to rocket module, 1 m, real packets from the C encoder | Zero corrupt packets accepted (CRC); drops match sequence gaps |
| C2 | Same, with servos moving and firmware running | Packet loss under 1 percent* over 10 minutes |
| C3 | Pad-wait endurance | Link stays up with no module reset over 60 minutes on the real battery and power setup |
| C4 | Range test at ground level, rocket module in a fiberglass mockup | Reliable link well past the maximum expected distance (apogee 266 m plus drift), for example 2x* |
| C5 | Orientation test, rocket tilted through several angles | Signal stays above the minimum usable level* at every angle in the expected flight envelope |
| C6 | Cut-off test | Ground software shows its no-data warning within 1 s of the radio stopping |
| C7 | Field kit setup | Someone else sets it up from the written steps in about 10 minutes* |

---

## 9. Interfaces

What you will want from others:
- Software lead: final packet fields and rate, UART settings on the flight computer, the ground app's parsing code.
- Electrical: flight computer pinout for the radio, the radio power rail, power budget input, who owns the comms board.
- Mechanical: antenna position, any airframe cutout, space in the electronics bay.
- Cris: safety and launch rules, radio rules at the launch site, the GPS tracker decision.

What they will want from you:
- Radio module current draw per mode, for the power budget.
- Antenna size, position and cable needs, for the electronics bay.
- Packet spec v2 and radio settings, for firmware and the ground app.
- Range test results, for the design review.
- Parts list and costs, for the BAM team.

---

## 10. Next three actions

1. Write up your break tests (settings, RSSI, loss) and compute the airtime for the real packet. Bring it to the first lead sync.
2. Agree the telemetry rate and packet fields with the software lead, using the airtime numbers.
3. Check with Cris on the GPS tracker scope and the comms PCB plan, and post your winter plan in the lead channel.

Checked: the airtime numbers are my own calculation from the standard LoRa formula with the stated assumptions. Not checked: any RYLR998 datasheet value, radio regulations, the comms PCB status, and the current team list.
