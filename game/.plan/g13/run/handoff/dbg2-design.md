# dbg2 design: bunker vehicle facing (B-102, keeps B-079, B-088, B-096)

## Root cause, all three attempts
The sim's `_walk` (understrike_floor11.gd:787) sets `ufacing` to the heading of the current waypoint segment. Waypoint
headings are a polyline's segment angles: they jump at every waypoint, by a lot on a side step and a little on a curve
(1.438, 1.571, 1.951 on ad18's leg 2). Every view rule so far filtered that signal by **time**:
- G12: draw it as is -> a side step flicks a row (B-079/B-096).
- fx36/fx47 ease toward it at the turn rate -> one-sample row 7 on the Leviathan side step (B-096).
- fx47 hold a new heading until it lasts 1.25 row-turn times -> on a real turn each waypoint restarts the hold, so the
  hull keeps its old facing for whole legs and pivots after the stop (B-102).
A turn rate alone also cannot follow the path: the IFV drives 0.216 tile a tick and turns 6.5 degrees a tick, so a
90-degree turn eased at that rate takes 2.9 tiles of driving. The filter must be by **distance along the path**.

## Model: the hull is the chord of its own path
A real vehicle's ends ride on its path (wheels roll, they do not slide sideways). So while it drives, the drawn hull
points from the path point `a` tiles behind its centre to the path point `a` tiles ahead, `a = min(HALF_LEN, 1.5)`
tiles (IFV 0.95, Leviathan 1.5):
- behind: the positions the vehicle actually passed (a per-unit trail, view only, trimmed to `a`);
- ahead: the rest of its order's path (`uorder.path`, floor waypoints, read only); without a path, the current position.
Consequences, by geometry, independent of speed and frame rate:
- A sharp 90-degree corner: the hull starts turning `a` before it and finishes `a` after it; at the corner it is 45
  degrees off both legs, never more; it is within 30 degrees of the new leg 0.27a (0.26 tile for the IFV) past it.
- Waypoint wobble (1.438/1.571/1.951) is averaged over 2a of path: nothing restarts, there is no timer.
- A sub-tile jog is averaged out: a 0.9-tile jog at 34 degrees moves the IFV chord at most about 16 degrees (same row);
  the Leviathan side step (1.7 tiles at 34 degrees) about 20 degrees: it stays in row 6. A larger move turns the hull.

## Rows
The drawn angle only matters through its sprite row (8 x 45 degrees). Three row rules, view only:
1. One row per update at most (a step is never 45 degrees).
2. Dwell: a row, once entered, is kept for FACE_ROW_TICKS = 4 ticks (0.2 s, 12 frames at 60 fps). The angle may still
   move inside that row up to its edge. So no row is ever shown for one frame, whatever the input.
3. Hysteresis while driving: the hull enters a new row only when the chord is at least FACE_ROW_MARGIN (0.12 rad, 7
   degrees) inside it, so a chord that just grazes a boundary does not flick a row.
While driving the angle follows the chord with no turn-rate lag (rules 1 and 2 pace what is seen: a turn from rest of
90 degrees shows the diagonal for 4 ticks and is done in about 5 ticks = 1 tile, more than 45 degrees off for one tick).

## When it does not drive
- Stopped (no movement for FACE_STOP_TICKS = 4 ticks): the goal is the sim's `ufacing`, at the size turn rate
  (Trips13.turn_rate) as before; the trail is cleared (the next drive starts from the hull it has then). A one-tick pause
  keeps the chord.
- Trips keep their own facings: a unit with a link trip turns toward its sim facing at its turn rate (unchanged).
- Work posts and B-079: a machine at its post turns to the post facing; a machine working the eye inside the chamber
  turns only toward the eye (`_eye_facing`, unchanged), at its turn rate.
- Snaps: first sight, a placement or teleport (moved more than FACE_JUMP 3 tiles in one update) and a load or rewind
  (tick goes back) show the target at once and reset the trail.

## Scope
- View only (`presentation/view/under_floor_view.gd` facing region: `_update_faces`, `_face_goal`, FACE_* consts,
  `_held_facing` replaced by `_hull_goal` + `_path_point`/`_trail_point`/`_row_step`). State keyed by unit id, never
  saved. Reads `ufp`, `ufacing`, `uorder.path` (A27: reads only). Nothing in sim/ changes; hash5 unaffected.
- G12 mode uses the same view and the same rules (`_update_faces(w, false)`); G12 borers at a post keep their old
  behaviour (skipped, as before).
- Accepted limit: the stop turn (path ends on a short diagonal, sim `ufacing` differs from the hull) is a turn on the
  spot at the turn rate, as at 7cd30e7b; ad18 finding 4 leaves that to the owner.

## Tests (tests/test_face_ease13.gd)
Fixture change, flagged: `_drive` moved the unit north whatever its facing; a vehicle in the sim always moves along
`ufacing`. The jog checks now drive the sim's own `_walk` along a waypoint path (straight, jog, straight, turn east),
so the travel, the facing and the path agree as in play. Every old assertion is kept.
New films-as-tests: a corner mid-path and a 90-degree start from rest (within 30 degrees after 0.6 tile, more than 45
degrees off for at most 0.5 tile, every row held at least FACE_ROW_TICKS); ad18's leg 2 wobble path; the B-096
Leviathan side step (no row change, no short row); a jog stays smooth; eye rule and snaps (kept).

## As built (dbg4): B-110, B-111, B-109, A-code-10 F5/F6
Root cause of B-110: the sim drives 0.216 tile a tick from its first tick whatever the hull's facing, while the row dwell (FACE_ROW_TICKS 4) let
the hull turn only one row per 0.2 s, so a turn of 180 degrees took about 3.4 tiles. The chord also folds on a reversal, and the chord of a corner
sharper than 90 degrees is itself more than 45 degrees off the travel (135: 0.33 tile; 160: 1.5 tiles at e8fe5b78).
Changes (presentation/view/under_floor_view.gd facing region only; sim untouched):
- `_hull_goal` keeps `travel` (heading of the last move) and `moved` (tiles this update). The driving goal is the chord clamped to within
  FACE_STEP_MAX of `travel` (only binds at corners sharper than 90 degrees, starts and reversals). A move that turns more than FACE_REVERSE (108
  degrees) from the last one restarts the trail at the point it turned from, so a reversed path is not averaged with the road it came by.
- Far rule (`_update_faces`, `_row_step(..., far)`): a driving hull more than FACE_STEP_MAX off its travel skips the dwell and the margin and turns
  `max(FACE_STEP_MAX, (off - 22.5 deg) * moved / FACE_SLIDE)`, FACE_SLIDE 0.2 tile: the rest of the way into the travel's own row, spread over
  about 0.2 tile of driving, at least a row an update. IFV (0.216/tick): into its travel row in one update (as G12's snap). Leviathan
  (0.065-0.072/tick): about a row a tick, 180 degrees in 3 updates. Under 45 degrees off, nothing changed: chord, dwell, margin as before.
- B-111: the margin now applies to a vehicle's own hull whether it drives or is stopped (`sticky` = not a trip, post or eye facing), so a stopped
  hull never changes row for a sub-margin difference; and on its last leg (`_last_leg`: one waypoint left, or none) the hull may enter the sim
  facing's row without the margin (`free_row`), so it usually picks the row it stops in while still driving, as G12 does.
- B-109: `_face_clear()` (faces, goals, `_face_tick = -1`) in open() and close().
- F5: `_trail_add`: a new point closer than FACE_TRAIL_STEP (0.05) to the kept point before it replaces the newest; trimmed by distance and
  capped at FACE_TRAIL_MAX (64) points.
- F6: test "a driven turn does not snap" now drives the sim's own `_walk` 130 degrees off the hull and checks the hull turned toward the travel
  but not all the way.
Numbers (evidence/s1/dbg4-legs.log, faces.py; the IV log lags the view one tick, so each instant reversal counts one tick even for G12):
IFV leg 4 >45 deg 0.22 tile (e8fe5b78 4.75 by ad19, G12 0.21), >30 deg 0.86 (G12 0.42); legs 1-3 0.00 tile >30 deg. Leviathan leg 4 >45 deg
0.22 tile (e8fe5b78 0.72, G12 0.07); spin r4, r6, r7, r0 one update each (row 7 one tick, was four). IFV leg 3 end: enters r5 on its last
moving tick, no row change after the stop (was r4 then r5 at t433). Leviathan leg 3 end: stays r4 (its chord never reached r5; sim -157.4 is
0.1 deg inside r5; G12 shows r5) and does not pop. Boring film: row 6 in 24/24.
Accepted limits: a far turn is fast (IFV: up to 3.5 rows in one update, like G12's snap; Leviathan 180 degrees in 0.15 s); a row may show for one
tick during a far turn. A sim-level pivot stays an OWNER CALL. The ordinary stop-turn (path ends on a short diagonal) is unchanged.

## As built (dbg5): B-118, trip vehicles driving their floor path
Root cause: `_update_faces` exempted every unit with a link trip (`_trip_units`) from the B-102/B-110 hull rules ("trips keep their own
facings"): its drawn facing turned toward the sim facing at Trips13.turn_rate (130 deg/s = 0.113 rad a tick for a one-bay vehicle) for the
whole trip, including the ordinary drives on a floor (to_portal: bay -> staging point -> eye; to_bay: eye -> bay). The sim drives at full
speed from its first tick, so a vehicle whose path starts behind its hull slid 1-2.6 tiles more than 45 degrees off its travel. It is per tick,
not per frame, and NOT 3x-only: HEAD at 1x gives the same (film before1: dep-ifv 2.59 tile; unit test at 1x: Atlas 1.56, IFV 2.60).
revc8's `_face_track` measures the right thing (fv._faces, which `_vehicle_slots` draws, vs the ufp delta); the films show the IFV and the
Atlas driving out of the bay tail first (evidence/s1/dbg5-before3-dep-*.png).
Change (presentation/view/under_floor_view.gd facing region only; sim untouched):
- `_trip_drive(id, u, g)`: a trip vehicle that is driving (`g.driving`), has an order (`uorder`) and is not in the ring (`_ring`) is treated as
  its own hull: chord goal, far rule, dwell, margin, last-leg free row, exactly as any vehicle (B-102/B-110/B-111).
- Kept as the trip's: the turn on the spot at the staging point (stage "turn": no order; turns at turn_rate and ends on the sim facing, so
  `_update_ring`'s `aligned` check still opens the ring), the drive out of the ring (`_ring`, order held as trip.pend; nose out = exit_angle),
  the drive into the ring (`_entering`, unchanged) and `_pre_emerge`.
Numbers (films, tmp/dbg5/trip5.gd via run5.sh, G13 practice, link opened by hand as ad20 b092; IFV and Atlas parked in A's B3 bay, real
network13_send_vehicle A -> B; tiles driven with the drawn face >45 deg off travel):
- before (verify = c11f6cab, same under_floor_view.gd as HEAD 47124e6c): 3x dep-ifv 2.38 (worst 122), dep-atlas 1.05 (worst 122); 1x dep-ifv 2.59.
- after (wt): 3x dep-ifv 0.00 (worst 15), dep-atlas 0.00 (worst 29), arr 0.00/0.00; 3x sim-thread on dep 0.00/0.00, arr 0.00/0.00;
  2x dep-ifv 0.00, arr 0.00/0.00; 1x dep-atlas 0.12 (one update at 70 deg, from (12.5, 2.6) west as revc9's Atlas), arr-atlas 0.00.
- tests/test_trip_face13.gd (4): Atlas from its bay and IFV eye -> bay (incl. a 180) at 1x/2x/3x updates <= 0.3 tile, staging turn at the
  trip's rate, ring keeps the trip's rate. HEAD: 2 FAIL (dbg5-failfirst.log), wt 4/4.
Limits: a few film segments are missing (driver's `_trip_of` lookup broke early: after1 dep-ifv, after2 dep-atlas, before1 Atlas); the
revc9 cave-in turn-back case is covered only by the unit test (to_bay drive), not filmed. Sim facing itself >45 off for 0.16-0.24 tile
on the Atlas's path corners (sim, not view; unchanged).

## As built (dbg6): B-123, a trip vehicle stopped with its order
Root cause: 9bda4cec's `_trip_drive(id, u, g)` needed `g.driving`, which `_hull_goal` drops after FACE_STOP_TICKS. A trip vehicle that stops
mid-path with its order kept (way blocked, lift or queue wait, A36 make-way stop) then fell back to the trip's rule: it turned at
Trips13.turn_rate to the sim facing with no dwell or margin. A hull held at a row edge by FACE_ROW_MARGIN while driving popped one row
4 ticks after the stop, which is B-111's defect.
Change (presentation/view/under_floor_view.gd facing region only; sim untouched): `_trip_drive(id, u)` = has `uorder` and is not in `_ring`.
A trip vehicle with its floor order now keeps its own hull, driving or stopped, exactly like a plain vehicle: the stopped goal is the sim
facing, eased to at turn_rate with the dwell and the margin. A driving vehicle is unchanged (the old and new tests agree whenever `g.driving` is true).
The trip's own facings are unchanged: the staging turn (stage "turn", no order), the drive out of the ring (`_ring`), into it (`_entering`)
and `_pre_emerge`.
F4 (A-code-15) is not real. SimWorld.step runs UnderstrikeFloor11.tick (the walk erases `uorder` at the target) before Network13.tick
(world.gd step), and `_tick_to_bay` erases the trip in that same step when the order is gone. No view update sees a to_bay vehicle at its bay
on its trip without its order. Test `test_b123_a_trip_ends_in_the_step_its_order_ends` checks this with a real `w.step()`.
Numbers:
- reva15 probe on wt: the trip stays `0.392/r0` x12 after the stop, the same as the plain one (evidence/s1/dbg6-probe-stop.log; HEAD popped at the 4th still tick).
- tests/test_trip_face13.gd now has 7 tests. HEAD view (c0a2e3d0, scratch copy via FACE_EASE_VIEW): 1 FAIL, the stop test at 1x/2x/3x
  (evidence/s1/dbg6-failfirst.log). On wt: 7/7. The 10-file list gives 128/128 TESTS OK (dbg6-tests.log). hash5 PASS 5/5 (dbg6-hash5.log).
- Films with ad22's trip5.gd on wt (copies in tmp/dbg6, own APPDATA), tiles driven with the drawn face more than 45 degrees off travel:
  - CUT=link 3x: dep-ifv 0.00, back-ifv 0.00, dep-atlas 0.00, back-atlas 0.00.
  - 3x without the cut: dep/arr IFV 0.00/0.00, Atlas 0.00/0.00.
  - CUT=link 1x: IFV 0.00/0.00, back-atlas 0.00, dep-atlas 0.12. That is one update at 70 degrees on its first moving tick from its
    parked default facing: the B-110 far rule, the same as dbg5's "1x dep-atlas 0.12". The vehicle was driving, a code path this change
    leaves alone. ad22's cut1 film shows 0.00 there only because its film's first Atlas frame was the second move.
Limits: a trip vehicle with no order that is not turning at the staging point still uses the trip's rule. Examples are one queued in its bay
(A25) and one standing at the eye waiting for the mouth (A28). This predates B-118 and is not measured. The corner test (stopped past a corner
eases to the sim facing) also passes on HEAD, so it guards the change but does not prove the fix.
