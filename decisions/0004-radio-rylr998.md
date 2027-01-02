# 0004 radio module: rylr998 (915 mhz)

- status: decided
- date: 2026-12-28
- owner: comms lead

## decision

the radio link uses the rylr998 lora module at 915 mhz. a ground-station board plugs into the laptop over usb, and a radio module sits on the flight computer.

## why

it is a ready-made module with a simple serial interface, which fits a student timeline. the comms team has units for breadboard tests.

## other options considered

none recorded.

## open questions

- radio and logging rates are set by the software lead and the comms lead.
- the link budget is in the link budget sheet and has not been signed off.

## what else this affects

flight computer pcb (uart and antenna placement), the packet format, the ground station software, and the power budget.
