# A-code-16: code and motion review of 4a9440b1 (B-123) and 0ab3ccee (B-124)

Reviewer: reva16 (built none of this). Tree: wt/game at HEAD 4a9440b1. Read only; no git writes.

## Verdicts
| Commit | Bug | Verdict |
|---|---|---|
| 4a9440b1 | B-123 a stopped trip vehicle with its order keeps its row | **ACCEPT** |
| 0ab3ccee | B-124 surface lift refusal true when one floor is free | **ACCEPT**, with F3 = **B-125** (cosmetic words, pre-existing, read only) |

## Runs (all mine)
- Targeted tests, 6 files: `RESULT pass=98 fail=0 files=6 time_ms=76763`, `TESTS OK` (evidence/s1/reva16-tests.log). My first launch of this run left a detached
  copy writing the same file; the log was rewritten by a clean second run, which is the one quoted.
- hash5: `HASH5 PASS (5/5)`, e.g. `seed 5 expected 08f5ed47fe37 got 08f5ed47fe37 MATCH` (evidence/s1/reva16-hash5.log; stdout tmp/reva16/hash5.out).

## 4a9440b1 (B-123)
Correct and minimal. `_trip_drive(id, u)` (under_floor_view.gd:894-895) = `u.has("uorder") and not _ring.has(id)`; the only caller is :720. One line of logic,
one comment, docs updated; sim untouched (hash5 PASS).

- **Exactly what changes.** Old and new agree whenever `g.driving` is true. The new-only case is a trip vehicle with its order, outside the ring, with
  `g.driving == false`. `_hull_goal` (:751-) sets `driving=false` only when first seen/placed (goal = raw) or after FACE_STOP_TICKS still ticks
  (:767-770: trail = [at], goal = raw). So in every new-only case `base` = `g.goal` = the sim `ufacing`, the same value the old trip rule used; the step is
  turn_rate*dt in both (drive false). The single behavioural difference is `plain` = true, i.e. the sticky margin in `_row_step`, which is the fix.
- **Trip facings kept.** Staging turn: `_approach_step` (trips13.gd:637-641) turns with no order (order given only at :651 after `turn_until`) -> trip
  rule, unchanged; guarded by the existing test_b118_the_staging_turn_stays_the_trips (passes). Emerge: `_hold_emerge` (:1050-1055) erases `uorder`
  during the drive out and `_ring` holds the id (:593) -> trip rule; test_b118_a_vehicle_in_the_ring_keeps_the_trips_facing passes. Entering and
  pre-emerge vehicles are `_entering` slots, not floor vehicles (:597-638, faced at :732-736), so `_trip_drive` never sees them. Lev/Atlas eye facing:
  `_eye_facing` makes `target != base`, so `plain` stays false, unchanged.
- **Stale trail/chord on restart: no new case.** Because the new-only case always has a reset trail and goal = raw (above), a stopped trip vehicle restarts
  exactly as a plain vehicle: first move builds the chord from the stop point. A pause shorter than FACE_STOP_TICKS keeps the chord, by design, for
  plain vehicles too and for trips before this commit (driving still true).
- **F4 argument right.** world.gd:688 `UnderstrikeFloor11.tick` then :689-690 `Network13.tick`; trips13 `tick` dispatches `to_bay` to `_tick_to_bay`
  (:1093), which erases the trip when the order no longer carries `net13_trip` (:1976-1978) in that step. The view runs after a step, so no update sees a
  to_bay vehicle on its trip with its order gone at the bay.
- **Tests honest.** test_b123_..._keeps_its_row is reva15's probe as a test, compares trip rows to plain rows and checks no row change after the stop at
  1x/2x/3x; it fails on the old view (dbg6-failfirst.log: `0.400/r1` from update 9). test_b123_..._past_a_corner passes on old code too, as dbg6
  says (a guard, not proof). test_b123_a_trip_ends_in_the_step_its_order_ends uses a real `w.step()`.

**F1 (words, no code).** The commit message says "2 guard kept facings"; the two non-fail-first new tests guard the corner ease and F4. The kept trip
facings are guarded by the two older B-118 tests. No action needed.

**F2 (limit, carried).** As dbg6 states: a trip vehicle with no order outside the staging turn (A25 queued in bay, A28 standing at the eye) still uses
the trip rule without margin. Predates B-118; not measured by me either.

## 0ab3ccee (B-124)
Every returned line is true. `_lift_error` (understrike11.gd:1055-1092) checks the floor-less reasons first (transfer, lift in use, power), then per
floor: operational, empty, reserved, then `_nearby_vehicles`, which is the same for every floor (`points` from the entrance, up=false). So:
- NO_VEHICLE_NEAR on any floor means that floor passed every floor check, and no vehicle is near for every floor that got that far; no floor can then be
  refused for "fills the lift" (needs riders). Returning only NO_VEHICLE_NEAR (hud.gd:1332-1333) is true: a vehicle near makes that floor take it.
- Without NO_VEHICLE_NEAR every floor has its own refusal and "No floor can take them. B1: ... B2: ..." (:1334-1337) is true.
- One floor-less reason everywhere returns it alone (:1330), except as F3.

The changed F7 test is stricter: `check_eq` on the exact text implies the old `begins_with`, and adds "no 'No floor can take them'" and "no floor list";
the removed "contains B1" assertion was the false wording itself. Fail-first against the old hud NOT VERIFIED by me (old copy prepared at
tmp/reva16/old_hud.gd, not run: stopped by the budget nudge).

**F3 = B-125 (cosmetic words, pre-existing, read only).** "The lift is moving vehicles between floors." contains "floor", so the floor-less test at
hud.gd:1330 fails for it, and during a transfer the card reads "No floor can take them. B1: The lift is moving vehicles between floors.  B2: The lift is
moving vehicles between floors." True but repeated per floor. Same before 0ab3ccee (that branch is unchanged). Not run.

## NOT VERIFIED
- No live film or play run of B-123 by me; dbg6's films (dbg6-film-*.log) not re-run.
- B-124 fail-first on the old hud not run; F3 is read only.
- The A25/A28 no-order trip waits (F2) not measured.
