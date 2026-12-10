# Brief: UA-04 SERAPH FLIGHT FLOOR (upper floor of the two-floor medical complex)
- Board id: `fl-seraph`. MAX_TOKENS: 900000. MAX_TOOL_CALLS: 180. MAX_WEB_FETCHES: 0.
- Script: `tools/art/g13_floor_seraph.gd` (spec file stem `floor_seraph`, name "UA-04 SERAPH FLIGHT FLOOR").
- Render folder: `.plan/g13/vtol/floors/out/seraph/`. Frames: 32.
- Owner answers this floor must show: 1, 3, 5, 6, 7, 8, 13 (receiving, triage, decontamination), 14. Read
  `_shared.md` in this folder first. The Seraph is unarmed: no weapons on this floor.
- Aircraft: Seraph, `SE` (tools/art/g13_seraph_anim.gd): about 24 m long, 20 m span, 5 m folded; rear ramp (`ramp`),
  split side doors (`door`), carries 16 stretchers.

## Openings (spec.tubes)
1. Cradle tube: shaft, axis n, rect [11, 19, -9, -1], gate [12, 18], deep false. The lift platform, the transfer
   cradle and the Seraph on it go in its `cross` (see `_seraph_tube` and `_seraph_hall` in the sheet 1 reference for
   the cradle, saddles, rails and hoist ropes; there the tube was one tile further west).
2. Hangar: room, axis n, rect [8, 10, -8, 0], gate [8, 10], hd 6: the Seraph's own hangar (answer 14), one stowed
   Seraph, wings folded, nose south.
3. Services lift: room, axis n, rect [5, 7, -2.5, 0], gate [5, 7], hd 4.5: medical supplies (door white with a red
   band). It can stay shut or bring a pallet of supplies up once.
4. Casualty lifts: two pits, rect [3, 5, 10, 12] and [5, 7, 10, 12], depth 5, down to the hospital floor
   (hospital-ship style: a dedicated lift straight to the wards; answer 14).

## Zones (tiles)
- Cradle lane x 12..18, y 0..8: cradle rails from the gate; the cradle stops with the Seraph's tail ramp at about
  y 7.5. A power top-up arm and a decontamination spray frame for the aircraft at the lane side (answer 6: the
  Seraph unloads casualties, is decontaminated and tops up power on the cradle).
- Casualty receiving y 8..9.4, x 11..19: stretcher teams meet the ramp; a receiving desk.
- Decontamination x 13.2..19.6, y 9.6..13.8: two walk-through decon arches with spray rings, a wash-down bay with a
  floor drain, a strip-off bench, bins; contaminated casualties go through it before triage (answer 13).
- Triage x 7.2..13, y 9.6..13.8: eight stretcher bays with monitor poles, each bay floor painted in a triage colour
  block (red, yellow, green; one black bay screened off), a triage officer desk with a big status board showing the
  wards below and their free beds; a mass-casualty overflow area marked on the floor (answer 13).
- Seraph pulse line x 5.3..11.4, y 0.3..8.6: two stations side by side, airframes along y (noses north), on
  `agv()` carts: 1 FRAME AND CABIN FIT (gantry, litter racks going in), 2 PODS - SYSTEMS AND TEST. The hangar door
  [8, 10] opens between and behind them; keep a clear lane from it. There is no room for a separate repair bay wide
  enough for a Seraph: make station 2 double as the repair and refit bay and label it so (say this in your final
  reply).
- Booth x 0.2..3.0, y 12.4..13.8.

## The loop (32 frames; one casualty run, keep the story)
- 0.00-0.18 the lift platform comes down the cradle tube with the cradle and a Seraph just back from the field
  (it enters view at the tube's rim). 0.18-0.32 gate leaves open and the cradle rolls in to the receiving spot.
- 0.32-0.38 ramp and side doors open. 0.38-0.74 four stretchers are wheeled off by medic pairs (kit `gurney()` and
  `walk()`): two go through a decon arch (spray on), all reach triage, then two are taken to the casualty lifts and
  ride down (the pit `cross`), with walking wounded following. Stretchers that end in a triage bay must match
  stretchers that started the loop there, or leave by a lift, so 1.00 equals 0.00.
- 0.60-0.74 the aircraft is sprayed down and tops up power. 0.74-0.80 ramp and doors shut.
- 0.80-0.90 the cradle rolls back into the tube, gate shuts; 0.90-1.00 the platform rises out of sight with it,
  going back up for the next run (non-stop evacuation runs, answer 13).
- Throughout: line crews and robots work, the status board changes, medics move between bays.

## Strip (8)
The cradle coming down the tube; rolling in through the gate; ramp down and stretchers coming off; decon arch
spraying; triage bays and the status board; stretchers going down the casualty lifts; aircraft spray-down and power
top-up; cradle going back up for the next run.

## Close-ups (suggested)
The Seraph on the cradle with the ramp down; decon arches; triage with the status board; the casualty lifts.
