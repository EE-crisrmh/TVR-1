# decisions

a short record of design decisions, one file per decision, so nobody has to dig through discord to find out why something is the way it is.

## how to add one

1. copy `template.md` to the next number, for example `0006-short-name.md`.
2. fill it in. keep it to one page. say what was decided, why, and what else was considered.
3. set the status: `decided`, `proposed` (a candidate nobody has signed off on) or `superseded` (say by which number).
4. open a pull request. the lead for that area reviews it.

if a decision changes, do not edit the old file. write a new one and mark the old one `superseded`.

## index

| number | decision | status |
| --- | --- | --- |
| [0001](0001-motor-h123w-candidate.md) | motor: aerotech h123w as the candidate | proposed |
| [0002](0002-gimbal-limit-5-deg.md) | gimbal travel limited to 5 deg | decided |
| [0003](0003-arming-screw-switch-mosfet-lockout.md) | arming: screw switch plus mosfet servo-rail lockout | decided |
| [0004](0004-radio-rylr998.md) | radio module: rylr998 (915 mhz) | decided |
| [0005](0005-split-licenses.md) | licenses: one per kind of work | decided |
