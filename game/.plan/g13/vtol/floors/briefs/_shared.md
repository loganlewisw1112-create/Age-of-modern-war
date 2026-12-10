# Shared by every floor brief

Vertical shafts (same place on every floor, because they pass through all of them):
- Main lift x 1..5, y 1..5 and stairs x 1..3, y 9..12, in the hall (the kit draws them).
- Central tube (50 x 50 m): behind the WEST wall, rect [-13.5, -1.0, 0.75, 13.25], gate [5, 9]. Only the Wyvern,
  Gryphon and Furies floors open a gate into it.
- Weapons and services lift: behind the NORTH wall, door [5, 7], room rect [5, 7, -2.5, 0], door height 4.5 m. It runs
  from the stores floor to every floor (answer 4: fast linear-motor weapons lifts, Ford-class style).
- Casualty lifts: two pits in the hall floor at rect [3, 5, 10, 12] and [5, 7, 10, 12] on the Seraph flight floor and
  the hospital floor; the Gryphon floor has the first one only.
- Interceptor ramp tube: behind the north wall at x 8..11 (Basilisk floor only).
- Medevac cradle tube: behind the north wall, rect [11, 19, -9, -1], gate [12, 18] (Seraph flight floor only).

On every floor (answers 7 and 8), unless your brief says otherwise:
- `wall_services()` along both back walls (fuel main, foam main, foam generators), skipping your gates and doors.
- A blast door on every opening: `gate_frame()` leaves on tube gates, `door()` on rooms. Doors that are used in the
  loop open and shut in it; the others stay shut.
- A hydrant point with a robot fuel arm (`fuel_arm()`) wherever an aircraft is fuelled.
- A launch-control booth at x 0.2..3.0, y 12.4..13.8 (kit `booth()`), screens lit, one or two controllers.
- Crews where answer 1 puts them (inspection, fitting, flying, troops, medics); robots where it puts robots (heavy,
  repetitive, dangerous work). About 10 to 20 figures, some walking with `walk()`.
- 14 to 22 numbered labels that together explain the whole floor, 3 or 4 close-ups (source size about 430 x 260 so
  two fit a row at double size, or 280 x 230 for three a row) and an 8-step strip (cells are 434 px wide).

Readiness (answer 5), to show where your floor has aircraft: Stowed (in the hangar, cold), Ready (on the launch rig
with power and fuel lines on), Alert (crew aboard, engines idling, a spinning `beacon()`).
