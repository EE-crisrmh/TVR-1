# hardware

electrical boards for tvr-1, made in kicad 9. one folder per board.

| folder | what it is |
| --- | --- |
| `buck-converter/` | demo board, copy how it is set up |
| `flight-computer/`, `power/`, `ground-station-radio/` | placeholders for the real boards |
| `lib/` | shared symbols (`tvr1.kicad_sym`) and footprints (`tvr1.pretty`) |
| `KiCAD/` | older flight controller + usb dongle v1.0 schematic |
| `kibot.yaml` | what the automatic build makes |

## workflow

1. each board has one owner at a time. kicad files do not merge, so two people must not edit the same schematic sheet or layout at once.
2. make a branch, for example `hardware/power-schematic`.
3. edit in kicad 9. run erc in the schematic editor and drc in the pcb editor, and fix the errors.
4. push and open a pull request into `main`. github runs erc and drc again and builds the outputs.
5. another person on the electrical team reviews it. merge only when the check is green.
6. hold a design review before every fab order.

## getting the outputs

open the pull request, go to checks > hardware > summary, and download the board's zip at the bottom. it has the schematic pdf, gerbers, bom, step file and 3d pictures. import the step file into onshape to check the fit.

## adding a board

1. make a kicad project where the folder and file names match: `my-board/my-board.kicad_pro`. the automatic build finds it by that name once it has a pcb file.
2. copy `sym-lib-table` and `fp-lib-table` from `buck-converter/` into the folder so the shared `tvr1` library loads.
3. add a short `readme.md`: what it does, input voltage, and limits.

put any custom part in `lib/`, not inside one board. check its pins and pads against the datasheet, and have a second person check too.
