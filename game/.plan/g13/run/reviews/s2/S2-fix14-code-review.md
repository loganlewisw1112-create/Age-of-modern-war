# S2 fix round 14: code review (reva29)

Scope: commit b2c873a54 (B-237) on g13-s2, parent d1bc8b4b0 (`git rev-parse --short HEAD` = b2c873a54). Files: sim/systems/trips13.gd,
tests/test_carrier_route13.gd. Read first: RUN/handoff/s2-dbg21.json, orch answers `trips13.drives` (seq 7498) and `B-237` (seq 7525),
BUGS.md B-237, CONTRACTS.md A58, reviews/s2/S2-fix13-code-review.md.

## Verdict: ACCEPT

The fix meets the two orch rulings: a Hold vehicle is a still hull, and only the carrier is ever re-ordered. With network13 off, none of the
changed code can be reached. The re-plan can't loop every tick against a fixed set of still hulls, and `_detour_nodes` always ends. All five
mutants are KILLED. The four targeted files pass, 131/0, TESTS OK. I logged one new minor bug, B-238 (performance on the waiting path). It does
not block this round.

## Evidence I ran
- Mutants: `bash RUN/tmp/reva29/run29.sh > RUN/tmp/reva29/run29.out` (mut29.py, muts.txt, M1-M5 .old/.new). Each `.old` matched once. Every
  mutant ran test_carrier_route13 and test_trips13. After each one, the file showed `RESTORED sha_after=1b65b398... identical=True` and
  `CMP Mx silent (restored)`. At the end, `git diff --stat HEAD -- sim presentation tests` was empty.
- Targeted tests: RUN/evidence/s2/reva29-tests.log, `RESULT pass=131 fail=0 files=4 time_ms=427690`, then `TESTS OK` (test_carrier_route13,
  test_trips13, test_portal_load13, test_practice13s2).
- I ran one Godot at a time, and every run ended on its own.

## Findings

1. **Spec: the player's Hold is never overridden, and only the carrier is moved. Verified (code read plus tests).**
   - Both `_way_spoiled` re-plans (`_tick_to_bay` and `_tick_to_portal`) erase and set `uorder` only on the trip's own carrier.
   - The re-plans are guarded by `kind == "carrier"`.
   - They run only after the `net13_trip == trip.id` check, so a player order given to the carrier ends the trip before any re-plan runs.
   - `_lane_scan` puts a Hold vehicle in `held`, never in `idle`, because `idle` needs an empty order. So `_send_clear` never re-orders it.
   - `_make_way` also selects only vehicles with an empty order (trips13 `_make_way`, `uorder ... is_empty()`).
   - `_held_in_lane` asserts that the Hold order is kept. In the b237 lift tests, the vehicle moves only on the test's own player `move` command.
2. **G12 / network13 off: identical (code read).**
   - `_still`, `_moving`, `_drives`, `_lane_scan`, `_traffic`, `_way_spoiled` and `_clear_way` have no callers outside trips13.gd.
   - The only outside caller of the changed `lift_spots` is understrike_floor11.gd:966, behind `net13 := w.sys_state.has("network13")`.
   - `lift_held` is now called only from tests. practice13 calls `eye_ticks`, which is G13 only.
   - I did not rerun hash5. The orch reported HASH5 PASS (seq 7589, RUN/evidence/s2/dbg21-hash5.log).
3. **`_drives` and the make-way order: the same as HEAD, proved by case split.**
   - Old behaviour for a `net13_way` order: if phase != plan and the path is empty, return `pend`; else return true. That equals
     `pend or phase == plan or path not empty`, which is the new expression.
   - Non-make-way orders change from `not order.is_empty()` to `_moving(v)`. A Hold order now counts as standing (the seq 7498 ruling).
   - Side effect: an orderless unit with `understrike_march` now counts as driving. Marches are infantry only (`_squad_for_march`,
     understrike11.gd:470), and `_mouth_out_busy` scans `floor.vehicles`, so in practice nothing changes.
   - M4 shows the tests pin this rule.
4. **Can the re-plan thrash? No loop against a fixed set of still hulls. A retry cadence exists only on the blocked branch.**
   - `_clear_way` accepts a way when `best >= start = min(0, _room_of([from]))`. `_way_spoiled` re-checks with the same function
     (`_hull_room`, which is what `_room_of` uses with obb true) and the same threshold `min(0, _hull_room([ufp]))`.
   - The floor-planned path (path [], room >= ROOM_GAP) comes from the same `find_path` arguments that Floor11 re-plans with (phase plan to
     final, understrike_floor11.gd:834).
   - So a freshly accepted way is not judged spoiled on the next tick unless the set of still hulls or their poses changed.
   - On a blocked re-plan the carrier is left with no order. `_way_spoiled` then returns false (empty path), and the retry goes through
     `exit13` / `_stopped_short` with `ROUTE_RETRY` = 10 ticks.
   - A non-blocked re-plan has no cadence. It runs once per change in the still set. In the cases below it can run every tick (code read,
     NOT VERIFIED by a run):
     - (a) An orderless vehicle near raiders. Floor11 `_step_toward` moves it each tick, but `_still` counts it as still, as it did before this
       commit.
     - (b) A vehicle the player switches between Hold and Move every tick.
     - (c) Two carriers. One that waits with no order is a still hull for the other, so the other one can stop too. Both then retry every 10
       ticks. If each one's way crosses the other's standing hull, they wait for each other indefinitely, each showing a named reason. That is
       a possible mutual wait, not a thrash. The hall-traffic rules may prevent it. NOT VERIFIED.
   - (d) Design note. The first plan takes the shortest way whose least room is at least the start bottleneck. When a carrier starts touching
     a hull (start < 0), that way can include a later touching stretch. Once the carrier has driven clear, `_way_spoiled` judges that stretch
     against 0 and re-plans. The carrier then detours or waits mid-floor. That is A58-correct (overlap is never accepted), with one re-plan
     and no loop.
5. **`_detour_nodes` always ends, and its cost is bounded.**
   - The BFS visits each cell at most once (`prev`). `Floor11._enter` accepts only hall cells (20 x 14, `is_hall`) or the floor's finite
     `open` cells, so the search covers at most about 280 cells plus the open cells.
   - Blocking costs (2r+1)^2 box gaps for each still hull, with r = ceil(|half|) + 1 (about 81 for a Leviathan).
   - It is deterministic: fixed direction order, the vehicle list order, and dictionaries used only for lookup.
   - Correctness does not depend on the BFS. The turn cells are only candidate nodes, and every leg is checked again by `_search`
     (`_leg_ok` and hull room). A 1-cell corridor that is too narrow for the hull is rejected there.
6. **Speed: the grid search runs only on the would-wait path, as claimed. That path now costs more (B-238). A per-tick check was also added on
   the driving path.**
   - `_detour_nodes` runs only when `obb and found.best < start`. Call sites: `_drive_to` and `_drive_off` (including their 10-tick
     retries), and `eye_ticks` at stage lift (practice13 `_enter_in`; that stage lasts one tick).
   - On that path, a second `_search` rebuilds every leg from scratch: `legs := {}` sits inside `_search`, and the key `min*n+max` depends on
     n. So each blocked retry runs two full O(n^2) leg searches plus the BFS.
   - Measured on the same 400-tick held test (`test_a_vehicle_that_leaves_no_way_holds_the_carrier_until_it_leaves`):
     - 3614 ms at d1bc8b4b0 (reva28-tests.log);
     - 4610 ms and 4930 ms at b2c873a54 (dbg21-tests-r2.log, reva29-tests.log).
     - That is about +30%, roughly 100-120 ms of sim time per retry, every 10 ticks, for each held carrier.
   - Under M2 (detour returns []), the long-way test took 47895 ms instead of about 1.8 s. The carrier waited and retried for 3000 ticks, which
     shows what a long hold costs.
   - New on the driving path: `_way_spoiled` runs every tick for each carrier that has a final or exit path. It costs `_still` plus
     `_hull_room` over the rest of the path, for each nearby still hull, posed every 0.25 tile. That is a few hundred `_box_gap` calls per tick
     at worst.
   - The perf bench should watch:
     - (i) ms per tick with one and with two carriers held by a parked hull;
     - (ii) ms per tick during a raid with carriers driving (finding 4a);
     - (iii) `_way_spoiled` with 10 or more parked vehicles on a floor.
7. **Reasons name the blocker. Verified.**
   - `_blocker_name` picks the still hull with the least hull room along the drive. Strict `<` keeps the first one in vehicle order.
   - `_waits_route`, `_waits_lift` and `_traffic` match on prefix and suffix, so the clear-wait, queue (`_queue_key`, `_off_floor_claim`) and
     mouth (`_mouth_busy`) logic still recognise the named reasons.
   - Minor wording point: `_note_lift_block` names the hull nearest the carrier's own G12 landing, not necessarily the one that covers all six
     spots. No bug id.
   - `trip.lift_block13` is a new trip key, written only in the sim tick through `lift_spots`, and erased when the hold clears. Saving it is
     covered by test_save13s2 only through the orch's run, which I did not rerun (NOT VERIFIED).
8. **Tests: honest. No assert was weakened. The independent measure is right.**
   - `_standing()` re-implements the A58 still rule: has `ufp`, no move or attack_move order, no march. It is written in the test, so the gap
     measure doesn't use `Trips13._still`. M3, which changes the code's rule only, is killed by 7 tests through real overlaps.
   - Limitation: `_gap` doesn't measure vehicles that hold a move order while standing (for example blocked or queued). That matches A58,
     which is about still vehicles.
   - The changed `_ride_with_still_rider` guard is stricter, not looser: it still rejects any driving order, and for `stop` it rejects any
     order at all.
   - The `WAIT_LIFT` asserts were changed to the named form (exact string) and the "cleared" check to a suffix match. Both are at least as
     strict.
   - The two tests ruled in seq 7525 are present, with gap >= 0 on every tick, the trip ending, the named reason, and Hold kept:
     `..._beside_the_way_outside_the_lane_lets_the_carrier_pass` and `..._in_the_portal_lane_holds_the_carrier_until_it_is_moved`.
   - Its fixture checks that the Hold hull is outside the lane (`_lane_scan(...).busy == ""`).

## Mutant table (each run on test_carrier_route13 + test_trips13; RUN/tmp/reva29/run29.out)

| id | mutation (trips13.gd) | result | failing tests |
|---|---|---|---|
| M1 | `_way_spoiled` returns false (no re-plan) | KILLED (95/1) | b237 end spot never overlapped |
| M2 | `_detour_nodes` result replaced by `[]` | KILLED (95/1) | b237 door row long way round (47895 ms) |
| M3 | `MOVING_ORDERS` += "hold" (Hold counts as moving) | KILLED | 7 b237 tests (lift_held, landing, lane, beside, end spot, door row, named Leviathan) |
| M4 | `_drives` ignores the make-way branch (`if false and ...net13_way`) | KILLED (95/1) | test_trips13 b103 make-way order counts only while it moves |
| M5 | `_blocker_name` always "vehicle" (name dropped) | KILLED (90/6) | b235 rider, b237 named Leviathan, door row, end spot, landing, lane |

Every mutant was restored with a matching sha and a silent `cmp`.

## New bugs
- **B-238** (minor, performance, A58 waiting path): the second `_search` after `_detour_nodes` recomputes every leg, so a carrier held by a
  parked hull costs about 30% more per 10-tick retry than at d1bc8b4b0 (3614 ms to 4610-4930 ms over the same 400-tick held test). Suggested
  fix: keep the leg cache across both searches with keys that don't depend on `n`, or skip the second search when the BFS adds no new nodes.
  The perf bench should confirm the per-tick cost.

## NOT VERIFIED
- hash5 and the network13-off hash: I did not rerun them (code read only; the orch's HASH5 PASS was taken on trust).
- Every-tick re-plans in cases 4a/4b, and the mutual wait between two carriers in 4c: code read, no probe.
- Saving and loading `lift_block13` (test_save13s2 not run by me).
- Per-tick cost of `_way_spoiled` on a floor with many parked vehicles: estimated, not measured.
