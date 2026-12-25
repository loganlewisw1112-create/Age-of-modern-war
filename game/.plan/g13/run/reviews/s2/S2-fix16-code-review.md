# S2-fix16-code review: 9ad8be10d..9c3ebf765 (45fb864c1 B-239/240/241, 9c3ebf765 B-242)

Reviewer: reva31 (Opus 5.5), independent; I wrote none of this code. Files: `sim/systems/trips13.gd`, `sim/systems/understrike_floor11.gd`,
`tests/test_carrier_route13.gd`. Binding rulings: CONTRACTS A58; orch answers `A58.pose` (seq 7693) and `trips13.drives` (seq 7498).

## Verdict: ACCEPT WITH FINDINGS

- The pose fix holds. In every test and probe, a carrier stood by the movement-time check kept gap >= 0, and the stood carrier is named
  in its reason. With G13 off the code is G12 exactly.
- Liveness has one real gap. On the lift-landing drive (stage "lift", a floor other than the portal floor), a vehicle that came to rest
  on the way holds the carrier for as long as it stays. It never re-plans, though a way round exists (probe32, B-246). A58 says a carrier
  waits only when no clear way exists, and retries.
- A carrier stood this way keeps its move order, so other carriers' checks treat it as moving, not still (B-247, code read and probe32).
- Two test gaps: mutants M6 and M8 survive (B-248).

## Evidence I ran

- Tests: `RUN/evidence/s2/reva31-tests.log`: `RESULT pass=169 fail=0 files=6 time_ms=608443`, `TESTS OK`. The files were
  test_carrier_route13, test_trips13, test_portal_load13, test_practice13s2, test_understrike11 and test_understrike_works11, on clean
  code, run after the mutants were restored.
- Mutants: `RUN/tmp/reva31/mut.sh` + `muts.sh`, outputs `RUN/tmp/reva31/mut-*.out`, summary `muts.out`. Each mutant was applied with
  sed, its diff was shown, test_carrier_route13 was run (21 tests), and the file was restored. Every one printed `restored (cmp silent)`.
  At the end, `cmp` of both files against `RUN/tmp/reva31/*.orig.gd` was silent and `git diff --stat -- sim tests` was empty.
- Probe31: `RUN/tmp/reva31/probe31.gd` + `probe31_case.gd` -> `probe31.out`. It compares the movement stand with the trips spoil check,
  and measures the `_block_sig` cost.
- Probe32: `RUN/tmp/reva31/probe32.gd` + `probe32_case.gd` -> `probe32.out`. It uses the B-242 fixture with a vehicle that never
  leaves.

## Findings

1. **G12 identity: holds.** `_walk_clear` short-circuits on `w.sys_state.has("network13")`, so with network13 absent it is
   `_walk(unit, order, speed)` exactly. With G13 on, `step_blocked` is reached only by an order carrying `net13_trip`. It returns false
   unless `carrier_order` is true, meaning `unit.uorder` is the same dict `_follow` received (from `_tick_unit`) and its trip's kind is
   "carrier". It also returns false for an empty path or no `ufp`. Make-way orders (`net13_way`, trips13:1928) carry no `net13_trip`.
   Passenger and other trip vehicles are not carriers. Infantry never hold a carrier trip. Only the two `_follow` call sites changed, and
   no other `_walk(` caller exists in floor11 (grep). The step check uses the same speed as `_walk` (`Content.unit(def).speed * DT`) and
   sweeps exactly that step, waypoint turns included. Its end pose is an exact sample of `_hull_room`.

2. **Liveness, lift-landing drive: the carrier is held for as long as the vehicle stays, and never looks for a way round (B-246,
   minor-major).**
   - On a non-portal floor the drive to the lift is a plain G12 path. `_order_to_eye` sets `phase: "plan"`, and Floor11 `_follow`
     builds the exit path with `find_path` (cells only). `_follow` keeps that path while the phase, route and `exit_pos` stay the same.
   - `_tick_to_portal` runs the `_way_spoiled`/`_spoil_step` check only when the carrier is on the portal floor.
   - So `step_blocked` stands the carrier on every tick and nothing re-plans.
   - Probe32 (B-242 fixture: Hold right ahead, never released): `after 1200 held ticks: trip_left=true ticks_moved=0 path_changes=0
     stage=lift reason='Waiting: a parked MB-12 Atlas blocks the way to the portal.' order_type=move gap=0.015`. From the same pose,
     `Trips13._clear_way(... LIFT_LANDING ...)` gives `blocked=false path_pts=3`, so a clear way round exists.
   - The wait is safe (gap >= 0) and has a reason, so it is not a silent freeze. But it is not "waits only when no clear way exists,
     and retries".
   - Because that path never avoided hulls, a vehicle parked with no order on the G12 lane to the lift (no Hold needed) gives the same
     endless stand, once the carrier reaches it. Before B-241 the carrier drove through it, which was an A58 overlap. This is code read
     only: NOT VERIFIED by run for the no-order case.
   - Fix idea: give the lift drive on a non-portal floor the same `_way_spoiled`/`_spoil_step` replan cadence, using `_clear_way` to
     `LIFT_LANDING`, as `_drive_off` does for phase exit.

3. **Liveness, stand against the trips pass on the portal and bay stages: no disagreement found.**
   - When `step_blocked` stands a carrier, the same tick's trips pass sees the same still set. Movement only adds still vehicles, and
     the trips pass runs after movement (world.gd order, per B-241).
   - `_way_imminent` sweeps the step plus `IMMINENT_SLACK`, so it stops the carrier ("stop", order erased, `route_retry`), or
     re-plans when `replan_at` is due.
   - One theoretical gap remains. `_way_spoiled` samples the whole path every `HULL_STEP` (0.25 tiles) from `ufp`, while the step end
     is an exact pose. A graze shorter than one sample gap could make `step_blocked` true while `_way_spoiled` is false. The carrier
     would then stand with the reason kept and never re-plan.
   - Probe31 searched for this. For each candidate hold pose beside the carrier's first leg, it simulated the carrier's steps with
     `Floor11._walk` and asked whether the first touching step came where `_way_spoiled` was false. Over about 17,000 candidates
     (`PROBE scan none, tried=...` x12; step 0.12 tiles), none was found. Not reproduced.

4. **Liveness, two carriers: the stood carrier is a moving hull to the others (B-247, minor, code read plus probe).**
   - A carrier stood by `step_blocked` keeps its move order, so `_moving` is true and `_still` leaves it out. Probe32:
     `stood carrier counted still for another vehicle's check (_still): false (its order type move)`.
   - On the portal and bay stages this lasts one tick, because the trips pass erases the order on "stop". On the lift-landing drive
     (finding 2) it lasts as long as the hold.
   - So another carrier's `step_blocked`, `_way_spoiled` and `_clear_way` do not see the standing carrier's hull, and can drive into it.
     That breaks A58 in substance ("gap >= 0 from every still vehicle"), because it is physically still. `_drives` would also count it
     as passing by.
   - The two-carrier run is NOT VERIFIED; I built no two-carrier fixture.
   - A mutual block, where each carrier waits on the other, needs one of them still with no order and the other stood with its order.
     I found no stage that gives that pair on one floor, so it is NOT VERIFIED.
   - Lift transfer: the exit `_walk_clear` returns true at the landing only once the path is empty. `step_blocked` is false for an
     empty path, so `_queue_transfer` is never skipped. A carrier on phase "lift" returns in `_tick_unit` before `_follow`. No issue
     found.

5. **Reason wording and HUD.**
   - On the lift-landing drive `_note_step_block` uses `WAIT_PORTAL_TAIL` ("blocks the way to the portal."). The lift drive is the
     first part of the way to the portal, so it is true, though "the way to the lift" would be more exact (wording only, no bug).
   - On the arrival side the tail is "its bay" (phase to_bay), which is correct, and M7 shows a test pins the tail.
   - The reason reaches the bunker HUD: `bunker_hud.gd:264` -> `FloorCard13.carrier_line` appends `trip.reason`. The network page
     (`network_page13.gd:870`) shows it too. `freight_page13.gd` shows no trip reasons, only command-preview refusals; this is not
     new.
   - `_clear_wait`'s early return applies only when `step_block13 == w.tick`, which means movement stood the carrier this very tick.
     On the first free step the next trips pass clears the reason (by code read). After a "replan" the old reason stays for one tick at
     most.
   - No test checks that the reason clears once the way opens. M6 (early return whenever `step_block13` exists) survives (B-248).
   - `step_block13` is never erased. It is a dead int on the trip after use: harmless, saved, G13-on only.

6. **Signature: exact and cheap enough.**
   - `_block_sig` now holds the four cell sets as sorted `Vector2i` lists plus `String(hall13)`. The B-240 test checks moved cells,
     build order, hall and a save round trip. M5 (counts again) is killed.
   - Probe31 cost on real fixture floors (44/30/3/0, 52/0/0/0 and 37/0/0/0 cells):
     - new form: 5.5-11.0 us per call;
     - count form: 0.8-1.4 us;
     - build plus compare: 4.3-12.0 us.
   - On synthetic grids: 500 cells 58 us, 2000 cells 230 us, 5000 cells 875 us per call.
   - It is built once per blocked `_clear_way` (at most once per ROUTE_RETRY = 10 ticks per held carrier), so at 2000 cells that is
     about 23 us per tick per held carrier.
   - The stored signature grows a trip in a save by one `Vector2i` per floor cell, while the carrier is held. I did not measure a full
     floor's real cell count: NOT VERIFIED.

7. **Tests: mostly test the claims (gap >= 0 by the test's own `_standing` rule, named reason, resume). Gaps: M6 and M8 (B-248).**
   - M8 drops "more than its own pose" (the step is refused whenever it touches at all). It survives, so no test has a carrier that
     already touches a still hull and must be allowed to step away. Under M8 such a carrier would stand forever.
   - The B-242 test checks the reason's text exactly (kills M3 and M7) and the stored tick, but not that it clears.

## Mutant table (test_carrier_route13, 21 tests; all restored, cmp silent)

| id | mutant | result |
|---|---|---|
| M1 | `_walk_clear` ignores `step_blocked` (`if false and w.sys_state...`) | KILLED 18/3 (b242 gap -1.347, reason empty) |
| M2 | `step_blocked` always false (`if true or not carrier_order...`) | KILLED 18/3 |
| M3 | `_note_step_block` sets no reason (`if false: _say(`) | KILLED 20/1 |
| M4 | `_clear_wait` has no early return (`if false and ...step_block13...`) | KILLED 20/1 |
| M5 | signature uses the four counts again | KILLED 20/1 |
| M6 | `_clear_wait` keeps the reason whenever `step_block13` exists (stale reason) | **SURVIVED** (TESTS OK) |
| M7 | tail always "its bay" | KILLED 20/1 |
| M8 | `_touches_ahead` refuses any touch (`< 0.0`, no own-pose slack) | **SURVIVED** (TESTS OK) |

## New bugs (BUGS.md)

- B-246: the lift-landing drive on a non-portal floor never re-plans round a vehicle that came to rest on its way. The carrier stands as
  long as the vehicle stays, while a way round exists (probe32).
- B-247: a carrier stood by `step_blocked` keeps its move order, so other carriers' A58 checks treat it as moving and can drive into it.
- B-248 (tests): M6 (stale reason) and M8 (own-pose slack) survive.

## NOT VERIFIED

- A two-carrier overlap or deadlock run (B-247).
- The no-order parked-vehicle case on the lift drive (B-246; probe32 used Hold).
- The `HULL_STEP` sampling disagreement in finding 3 (searched, not found).
- A real full floor's cell count for the signature size in saves.
- Hash and determinism: not re-run here (revb13's scope).
