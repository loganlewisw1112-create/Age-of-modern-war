# S2-fix18 code review (reva34, Opus 5.5): 619fa9497..d41b9496f on g13-s2 (carrier sim)

Commits: 071de766c (B-251, B-252, B-254, B-255, B-258, B-260), 2f1e9253c (B-254 R1, B-260, B-261, B-262), d41b9496f (B-263, B-262 follow-up).
Files: sim/systems/trips13.gd, fullfloor13.gd, links13.gd, understrike_floor11.gd; tests test_carrier_route13, test_trips13, test_links13.
Rulings read (board.jsonl): A58.pose, A58.moving, b235.landing, B-262, carrier.g12move, parking.tests, b263.b235, floor11.lift_landing, trips13.drives.
All runs on a scratch copy (`git archive d41b9496f game` + .godot cfg, uid_cache.bin, imported), never in the worktree.

## Verdict
**REJECT.** Two of the fixes do not hold on the cases they were written for, and one new hold has no reason and no way out:
- B-262's "two vehicles never pick the same bay" fails when the first one skips a landing bay (finding 1, probe FAIL).
- B-261's ESCAPE_EPS (1e-4) is wider than the step check's OVERLAP_EPS (1e-6): the escape it finds is then refused step by step by the
  B-255 step check, so the overlapped carrier stands on its own way out (finding 2, probe FAIL on 2 of the 3 B-261 poses).
- B-258 holds every carrier in the cabin, trip or not, but a carrier with no trip (a player's own lift move) gets no reason anywhere and
  holds the cabin until the player moves the blocker (finding 3, probe FAIL: held 750 ticks, order and trip carry no words).
New bugs logged: B-269, B-270, B-271, B-272 (see BUGS.md; B-268 is another agent's HUD row).

Probe: RUN/evidence/s2/reva34-probe.gd.txt (scratch tests/test_r34probe.gd, extends test_carrier_route13), output RUN/evidence/s2/reva34-probe.log:
`RESULT pass=0 fail=3 files=1`.

## Findings
1. **B-269 (major, B-262 not fixed for a long vehicle): two vehicles moved off in one pass get the same bay.**
   - fullfloor13.gd:410-427 `_move_spot`: `_held(dest, entrance, -1)` marks a vehicle already ordered to `dest` at its *first free run*
     (fullfloor13.gd `_held`, `_first_run(taken, n)`), not at the bay `_move_spot` actually gave it. When that first vehicle skipped a run
     because its hull would cover the lift landing (the new `on_landing` skip), the second vehicle sees the skipped bay as taken and the bay
     the first one really got as free.
   - Repro (probe test_p1): the `_b262` fixture with the IFV (id 48) given def `a_mb_atlas` (one bay, half length 2.35; test_b262 itself shows
     bay 1 covers the landing for it). `_move_off` then orders the Atlas to (12.5, 2.6) on floor 42 and the carrier (id 74) to (12.5, 2.6) on
     floor 42: `P1 SAME_BAY=true`. After 1500 ticks the carrier stands at (9.29, 3.5) with `Waiting: a parked MB-12 Atlas blocks its way.`
     for good (its end spot is inside the Atlas; B-263 stands it, correctly, but it never parks).
   - The B-262 ruling, point (1): "two vehicles never pick the same bay". test_b262 only covers an IFV (lower id) + carrier, where no bay is skipped.
   - Same with two Atlases, or any vehicle with reach > 2.14 tiles at BAYS[0] (a_mb_atlas, a_mb_delver 2.2, a_mb_ironclad 2.2, a_cg_apc 2.1)
     ahead of another vehicle on a G12-bay floor (NOT VERIFIED beyond the Atlas case).
   - Fix idea: count the bays this pass actually gave (the order targets), not a fresh first-run per ordered vehicle.
2. **B-270 (major, A58 liveness; B-261 incomplete): an escape found with ESCAPE_EPS is refused by the step check's OVERLAP_EPS.**
   - trips13.gd:2595 accepts a leg up to `ESCAPE_EPS` (0.0001) deeper; every step of it is then checked by `step_blocked` ->
     `_step_blocker` (trips13.gd:1163), whose floor is `_room_floor` = pose - `OVERLAP_EPS` (0.000001, trips13.gd:1172-1176). The escape
     order (`_escape_order`, net13_trip, type move) goes through `Floor11._walk_clear`, so the leg the escape chose is refused.
   - Repro (probe test_p2, the three B-261 poses): escape found for all three, then each tick's step checked as Floor11 would:
     - pose (17.29, 2.52): 5 of 10 steps refused; first at n=0: ahead -0.55123105, pose -0.55122865, floor -0.55122965 (1.4e-6 deeper).
     - pose (14.19, 6.83): 4 of 16 refused; first at n=6: ahead -0.85426923, floor -0.85426921.
     - pose (4.69, 3.41): 0 refused.
   - Effect: the carrier stands on its escape with "Waiting: a parked ..."; on the lift drive B-252 re-plans the same escape every
     ROUTE_RETRY and it is refused again. The full-sim stall is NOT VERIFIED (static step-by-step check only).
   - test_b261 checks only that `_escape` returns a way (and `_escape_dips` with the same 1e-4), never that the carrier can drive it.
   - Fix idea: one tolerance for "not deeper" in both places, and a test that drives the escape through `w.step()`.
3. **B-271 (major, liveness + no reason; B-258 side effect): a carrier with no trip held in the cabin says nothing and keeps the cabin.**
   - trips13.gd:1300 `_lands_clear` = `carrier_order or is_carrier`, so `lift_spots` holds every carrier (understrike_floor11.gd:994-1007).
     The words come only from `lift_wait`/`_note_lift_block` (trips13.gd:1255, 1274), which return at once with no trip. The only other
     words are FullFloor13._move_words, and only for a fit-out's move-off.
   - Repro (probe test_p3): `_b262` fixture, IFV parked at (6.0, 3.25) on the G12 floor, the player orders the carrier there (understrike_order
     move to BAYS[1]). Held from t152 to the end at t901: `transfer={unit_ids:[74], ticks:0}`, order `{type: move, phase: lift, ...}` with no
     wait13, `trip={}`. No reason on the card, the order, or the Network page.
   - The orch B-262 ruling asks for a carrier that waits in the cabin to wait "with a named reason". A carrier held like this keeps
     `understrike_transfer` set, so the bunker's lift is busy until the player moves the blocker (NOT VERIFIED that other lift orders
     are refused meanwhile).
   - Fix idea: put the lift reason on the order (wait13, as B-263 does) when there is no trip.
4. **B-272 (low, B-251 bypassed on two G13 paths): `Floor11._ensure_positions(entrance)` without net13 in trips13.**
   - trips13.gd:1639 (`_start_or_queue`) and trips13.gd:2032 (`_prepare_mouth`) call `_ensure_positions(entrance)`, so net13 is false
     and `_home` uses G12's index. Network13.tick runs after UnderstrikeFloor11.tick (world.gd:698-700), so a vehicle that gets no place
     until these calls is placed at BAYS[1] inside a centred Leviathan, which B-251 fixed only for the Floor11 calls.
   - Reachability NOT VERIFIED (I found no path that adds a vehicle without ufp between the two ticks). Fix: pass true; both are G13-only.
5. **Note (pre-existing, not in these commits): an idle carrier with no trip that a player vehicle drives into never escapes.**
   - `_escape` is used only on trip stages (trips13.gd:849, 909, 986). A58.moving says the carrier "then escapes per B-243". With no trip
     and no order it stays overlapped. Not logged as a new row; for orch to rule whether a no-trip carrier must escape.

## What holds (checked)
- **G13 off.** Every understrike_floor11.gd change is gated:
  - `_walk_clear`: `w.sys_state.has("network13")`.
  - `_home`/`_ensure_positions`: net13 defaults to false, and Floor11 passes `w.sys_state.has("network13")`.
  - fullfloor13, links13 and trips13 run only with network13.
  - test_understrike11 is in the run below.
- **A player's vehicles are never moved or re-ordered by the new code.**
  - `_replan_plain` rewrites only the carrier's own order.path and keeps type and end spot.
  - `_move_off` only orders vehicles with no order; this predates these commits and the ruling allows it.
  - `_make_way`/`_send_clear` only changed their target to `_park_spot`.
- **Saved state.**
  - wait13, replan13 and stood13 live on `uorder` (entities); step_block13 and route_retry live on trips in sys_state.
  - `SimWorld.to_dict` saves both whole through `var_to_bytes` (world.gd:1192, save_system.gd:7), so they are saved, loaded and hashed.
  - `_replan_plain`'s `legs` is local to the call.
- **Determinism.**
  - `_step_blocker` walks `_hulls` in floor.vehicles order, and ties keep the first.
  - `_held` sorts the reserved ids. No new dictionary iteration without a sort.
- **Test changes.**
  - test_trips13 (2 lines): the expected home for a two-bay vehicle is the fixed BAYS centre (parking.tests ruling). Fair, still a constant.
  - test_links13: the main check now compares against `_park_spot`, the function under test, which is circular. The added constant check
    covers it only when the floor has G12's bays (NOT VERIFIED that this branch runs). Equal strength to the old `_home` form; fair.
  - b235 `[other, car]`: stricter, as orch ruled.
  - b242/b246: the fixture was only split (`_lift_drive_pose`); the Hold check was kept as it was.
- **Per-tick cost.**
  - `_step_blocker`: two `_hull_room` calls per hull per stepping carrier, over one tick's leg; linear in the vehicles on the floor.
  - `_replan_plain`: a full `_search`, at most once per ROUTE_RETRY per blocked plain order. `replan13` sits on the order, so a fresh
    player order (the same order re-given) resets it.
  - dbg29-perf.log: PRACTICE mean 1.59 ms/tick, max 73 ms. I did not re-measure.

## Test run (scratch, d41b9496f)
NOT VERIFIED. The 6-file run (test_carrier_route13, test_trips13, test_links13, test_fullfloor13, test_practice13s2, test_understrike11) ran for about 25 min with no result yet, because run.sh buffers its output. I stopped it (my own Godot 27364/21892) on the guard nudge at 72%. See evidence/s2/reva34-tests.log. The 3 probe tests ran: `RESULT pass=0 fail=3`.

## Mutants (scratch, RUN/evidence/s2/reva34-mutants.log)
NOT RUN (guard nudge). The 8 planned mutants (M1-M8: B-263 gate, B-255 hulls, B-258 lands_clear, B-262 target and on_landing, B-261 eps, B-263 replan, B-255 per-hull) are listed in the log. The probe failures above stand in as evidence that the fixes miss cases.

## NOT VERIFIED
- The full-sim stall of finding 2: I checked the steps one by one; the carrier was not driven through `w.step()`.
- Finding 3: that other lift orders are refused while the cabin holds.
- Finding 4: reachability.
- Finding 1 for vehicles other than the Atlas.
- Per-tick cost with many vehicles: not re-measured.
- No real window, no screenshots.
- The 6 test files and every mutant: not run to completion.
