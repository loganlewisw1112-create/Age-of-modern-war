# Ten dropship clips (owner brief 2026-12-22). Read after CLIP_GUIDE.md and WAVE2.md; this file wins where they differ
Owner: "approved animate it --- ill need a total of 10 full depth detailed clips of the dropship and all capabilites, launching, loading, etc, behind enemy lines hover deployment w units jetpacking out to ground then the slim jetpacks pop off their back when landed - something fucking sexy and tactical that shows off the dropship and its capabilites assisting the blackline units in full".
The ship is `dropship2.gd` (D), approved: change nothing in how it looks. 24 robots: 12 in the bay racks, 12 in the six belly pods (two each, `pod2.gd` by agent `pod2`, still in work).

| # | clip | owner of the work | story |
|---|---|---|---|
| 1 | ship_load | `load` | Two files run up the ramp, turn, back into the racks, clamps close in a ripple, ramp folds, door shuts, lights go red |
| 2 | ship_pods_load | later (needs pod2) | Pairs curl into pods, petals shut, claws hoist the six pods into the belly |
| 3 | ship_takeoff | `flight` | Cold start, thrusters light one after another, dust ring, legs unload one by one, lift, gear folds, tilt, gone |
| 4 | ship_flight | `flight` | Low fast run-in over hostile ground: banks, turrets track, dodges fire with flares, thrusters lean |
| 5 | ship_jet_drop | `jet` | HERO. Behind enemy lines, hover, rear door level, 12 robots jetpack down one at a time, land, the slim jetpacks pop off their backs, perimeter |
| 6 | ship_pod_salvo | later (needs pod2) | On the move, six pods fired in a ripple, slam in, open, pairs uncurl fighting |
| 7 | ship_land_storm | `load` | Hot landing, ramp hits the ground, 12 storm out and fan into a fight while the ship's guns cover them |
| 8 | ship_gunship | later | Fire support: launchers swing out, missiles, roof launcher and rear guns break a position ahead of advancing robots |
| 9 | ship_extract | `load`, if budget allows, else later | Team falls back in bounds to the ramp, turrets cover, last robot backs aboard as the ship lifts |
| 10 | ship_assault | last | Finale: pods, jetpacks, missiles and guns in one plan, about 30 s |

## Quality
- A 30 m, heavy machine: slow big inertia, lag between thrust and movement, nose dips before it goes, flares before it stops, hover bob and small roll corrections with thruster lean leading the movement, legs that compress and rebound, door and ramp that thump and settle. Never slides like a sticker.
- Robots: the standing rules (aimed fire only, head behind the sight, real weight and gravity, nobody in lockstep, no muzzle across a friend).
- Everything shown must really connect: feet on the ramp and floor, backs in the racks, hands on things, nothing passes through hull, door edge, thrusters or another robot. Prove it with sampled distances, then by eye.
- Tactical story readable by eye: big clear phases, lanes, a reason for every action. Enemies are generic soldiers from `victims.gd`, light blood only.
- No ropes. Robots cannot fly: the jetpack only brakes the fall and is dropped.

## Shared pieces
- `ship_fx.gd` (made first by `flight`, API posted on the board): soft flames that read in a plain clip render, downwash dust ring by height, hover motion helper (X from a path plus bob), missile, smoke trail, autocannon tracers and brass, flares, dust and shake on touch-down, muzzle points of all ship guns.
- `jetpack.gd` (made first by `jet`, API posted): the slim pack.
- Never edit another agent's file; ask on the board. Never edit `dropship2.gd`; if it lacks something post `need` to orch.

## Canvas and render
- `info()` may add `"views": [yaw_main, yaw_second]` (default [315, 0]) and `"K"` (pixels per canvas unit, default 6; use 4 for whole-ship shots). About 11.3 canvas units per metre: the whole ship needs about cw 380. Keep cw <= 460, ch <= 300. Pan with `ground` so the canvas stays small. Choose the angle that shows the action: the rear door is hidden by the tail from most angles; ship2_sheet.py lists the angles that show it.
- The ship costs about 14,500 faces a frame: use `fine: 0` for previews and whole-ship shots, build once per frame only. Cache per-robot plans in static data. Report seconds per frame.
- Preview in time windows, few frames at k=2-3. No video: the orchestrator renders with big.py. PC is shared: one Godot at a time each.
- Lengths 8-20 s. Post `clip.ready` is NOT used for these. When a clip is final post `fact ship.clip.done {"clip": name}` at once, then go on.

## Owner answers 2026-12-22: "a + b + c + more" for the list, "a and b" for the drop, jetpack = drops and smokes out. So 16 clips:
| 11 | ship_hot_drop | later | The hover drop straight INTO a firefight: enemy fire climbs at the falling robots, ship's guns and launchers cover them down, they land fighting |
| 12 | ship_shootdown | later | Hit by a missile, a thruster dies and burns, long heavy fall, crash slide, robots cut and climb out and hold the wreck |
| 13 | ship_night_raid | later | Night: only red lights, flames, tracers; silent drop on an outpost |
| 14 | ship_missile_defence | later | Roof launcher and turrets shoot down incoming missiles, flares, while it holds the hover for its team |
| 15 | ship_two_ship | later | Two dropships in formation arrive together, one covers while the other unloads, then they swap |
| 16 | ship_rearm | later | Turnaround at base: missiles reloaded, empty pods swapped, scorched armour replaced by robots, ready again |
ship_jet_drop stays "silent, then deadly".

## Owner decisions on pod loading (2026-12-22, second round)
- The ship's own claws lower the pods to the ground, pairs step in and fold, petals close, claws pull them up. No carts. Fast ripple front to rear, about half a second apart.
- Two clips: `ship_pods_load` (quiet, two guards) and `ship_pods_load_combat` (ring under fire, pairs peel off). Both end with the pods locked in and the ship lifting off.
