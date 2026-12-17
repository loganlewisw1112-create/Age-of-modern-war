Verdict: REJECT (code at ca33433b, diff 01185502..ca33433b over game/sim, game/presentation, game/tests). One blocking finding (the bunker view writes sim state), three minor, two notes.

Reviewer: reva5 (wrote none of this code). Read-only verify tree G13_Dev/verify/game at ca33433b. Probes in RUN/tmp/reva5/ (p1.gd, p2.gd), run with
`godot --headless --path verify/game -s <abs probe>`, APPDATA set to RUN/tmp/reva5/appdata. Nothing in the verify tree was written. Stopped early on the
guard's nudge at call 44, so some checks were not reached (listed at the end).

## Headline runs
- G13 off, five seeds: `HASH5 PASS (5/5)`, all five MATCH 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37 (evidence/s1/reva5-hash5.log).
- 17 test files (every test_*13 file, including test_network13 and test_orders13): see "Test run" at the end (evidence/s1/reva5-tests.log).

## Findings
1. BLOCKING. The bunker view changes the simulation. under_floor_view.gd:431: `_pre_emerge` calls `Trips13._lane_busy` by name. `_lane_busy`
   (trips13.gd:1066, :1095) calls `_send_clear` (trips13.gd:1102-1107). That gives an idle vehicle standing in the lane a `uorder` with `net13_clear` and
   calls `U._track(w, entrance)`. `_pre_emerge` runs from `_process` every frame (`_update_portals` -> `_update_ring`, under_floor_view.gd:340-355).
   (:433 `_hall_busy` also calls `Floor11._ensure_positions`, which writes too; that write was harmless in the control run below.)
   Reproduce: p1.gd runs the same match twice. An idle IFV (no trip, no order) stands in B's chamber lane at (5.5, -3.2), and an IFV is sent from A to B.
   One copy calls `v._update_ring(w)` after every step.
   - Without the view: `first_net13_clear_tick=143`, phases include `"at_portal": 36`.
   - With the view: `first_net13_clear_tick=50`, and the arrival never waits.
   - Result: `HASH_EQUAL_ALL=false first_differs_at_step=100` (evidence/s1/reva5-probe-viewmut.log).
   Control (p2.gd) with no idle vehicle: `CONTROL plain ... hashes_equal=true` and `CONTROL hall hall_wait_ticks noview=760 view=760 hashes_equal=true`
   (evidence/s1/reva5-probe-control-lift.log). So the cause is the `_send_clear` side effect.
   Why it matters: the match state depends on whether a player has that floor open, and on frame timing. That breaks R15 ("presentation reads only"),
   and a replay of a watched match will diverge. With the sim thread on, the main thread writes into the world (a possible race, NOT VERIFIED).
   The helper comment at test_portal_motion13.gd:1187 says `_update_ring` "only reads the world", which is false.
   Reachable in play: a vehicle the player leaves in a chamber, or a stager whose trip the sim ends (link lost; fx21 case b leaves the IFV there).
   Fix: give the view a pure lane query (no `_send_clear`, no `_ensure_positions`) and keep the send-home in the sim (`_at_end` / `_settle`). Add a test:
   the same run with and without the view, an idle vehicle in the lane, equal hashes.
2. MINOR. A lift rider held for the hall waits on the LIFT LANDING of the portal floor, not in its bay. A25 says it waits in "its own bay before it
   starts". trips13.gd:496-504: `_order_to_eye` sets stage "lift" with target `Floor11.LIFT_LANDING`. trips13.gd:920-922: `_start_or_queue` runs there.
   p2.gd LIFT rows:
   - `x0=3 t=260 queued_ticks=103 queued_at_lift_landing_ticks=103`
   - `x0=3 t=290` 73/73
   - `x0=8 t=320 queued_ticks=78 queued_at_lift_landing_ticks=78`
   Every run finished, and A's B1 was never over-full in these runs. While it waits there it stands where lift traffic comes out, on the portal floor,
   outside the free-space count (the passing exemption, understrike_floor11.gd:862). This makes finding 3 more likely.
3. MINOR (item 4, the lift exemption). The rules do allow it: C7 lane rule, A15 `passing_to`, understrike_floor11.gd:862. It is sound only while the
   passing vehicle really passes through. When its trip ends on the portal floor without going through, it stays there and fills a held bay.
   The test itself shows this: test_trips13.gd:1761-1783 (test_the_portal_bunker_destroyed_during_a_lane_wait, fx21 case b).
   - The IFV from B2 rides to B1 past the Leviathan's two-bay hold.
   - A is destroyed, and the IFV's trip ends "cancelled" on B1.
   - `_arrive` (new check at trips13.gd:1278) voids the hold. The Leviathan (no lift) then waits "Waiting at the portal: no free bay on B1", holding
     nothing, until the player moves the IFV (the test moves it by hand).
   `count_check` does not flag bays_used + reserved > arrival_bays. On the test change: the old expectation did not match the written rules, so the test
   was wrong. The new expectation, though, pins a gap in the rules: a hold promised at send is lost through an exemption.
   Suggested: a passing vehicle whose trip ends on a floor where it ignored a hold rides the lift on to a floor with room, or the overfill is counted and flagged.
4. MINOR (by reading, not run). `_pre_emerge` does not mirror every sim gate:
   - not `_next_busy` (the intermediate-bunker gate, trips13.gd:1145 in `_at_end`, :1239 in `_settle`);
   - not `_arrive`'s new hold check (trips13.gd:1274-1278: a reservation that is still there but void sends the trip to at_portal "no free bay").
   Expected effect: the emerge picture is drawn for up to `_carry.ext` ticks, then the sim keeps the vehicle in the link. That is the same pop fx22's
   tests guard against for raids and the hall. The view also calls `_lane_busy` for `returning` trips, which `_at_end` does not (in_link only), so
   finding 1's write fires for those trips too.

## Notes (by reading, no bug row)
- Starvation: an arrival waiting in the link yields only to a queued vehicle's standing point (`[at]` in `_hall_conflict`), not to its drive. A queued
  departure yields to every vehicle that is driving. So a departure whose drive crosses a convoy of waiting arrivals can wait for the whole convoy:
  both kinds recheck on tick%5 == id%5, and neither gets priority by trip id. The wait is bounded by what the player sends, but A25 promises trip-id
  order and no starvation. Not run.
- Deadlock: none found. Queued vehicles wait only on vehicles driving on the floor and on queued vehicles with a lower id. Arrivals are never on the
  floor, so no cycle forms. A to_portal vehicle waiting at the eye for link capacity gets it once arrivals go to at_portal, which is not one of the
  LINK_PHASES. The suite sweeps of 2, 3 and 5 vehicles, lift, three-bunker, re-route and west cases are the run-time evidence (see the test run).
- `_hall_busy` (trips13.gd:814-822) guesses the bay target from `vehicles.size()`. When `_arrive` then picks another floor, or `_settle`'s turned-back
  path picks a lift floor, the gate has checked a different drive from the one made. Cosmetic, not run.

## Fixes against their bug rows (read)
- B-051: `_settle` now checks `_floor_closed` both when arriving and when not. Root cause.
- B-052: `trapped()` = no end is the side's and at least one end is captured (A24). Both ends destroyed still follows the link-gone rule. Root cause.
- B-053: `_lane_busy` counts any vehicle in the chamber or door zone, with or without a trip. `_clear_after_cancel` runs only on a player cancel. A
  stager whose trip the sim ends is cleared later by `_lane_busy` while it is in the zone (through finding 1's path when the view is open).
- B-055: the wording is in place. B-058: `Links13._foreign` is checked before every Links13 order.
- B-059 / A26: `Links13.eye` swaps for origin.y >= 0, and the view's `info` swaps too (fx22 test). The lane and the cancel-clear use `portal_zone`
  "w" -> out (1,0), so both walls are covered. test_a26_* drive two west portals.
- Determinism: new sim code loops `_sorted(trips)` and floor arrays in order and uses integer ticks (tick % 5). Floats come only from find_path and
  Geometry2D, as in G12's floor code. New state (`trip.queued`, `trip.stage` "lift", `uorder.net13_clear`) exists only with network13 on.
  G13 off: HASH5 PASS.

## Tests whose expectation was changed (judged)
- fx21 (a), far bunker destroyed: a harness error. The events of `w.destroy` are emitted outside a step and cleared by the next one. The new
  expectation, both trips lost, matches A7/C7. OK.
- fx21 (b), portal bunker destroyed: see finding 3. The test was wrong against the written rules, but it now pins a gap in those rules.
- fx21 (c), bay taken meanwhile: one squatter plus the arrival's one bay is 2 of 2, which is legal. Two squatters exercise the void-hold path, and the
  bound was tightened to bays_used <= arrival_bays. OK, the test is stronger.
- fx21 (d), B-058 page row: the owner sync runs every OWNER_SYNC_TICKS = 20 (network13.gd:16, C9 step 1), so stepping 21 ticks is the documented
  delay. OK.
- fx19 send tick 160 -> 300 (test_trips13.gd:1540): `check_eq(saved, 1)` cannot pass without a real lane wait. The timing moved with fx17's staging. OK.
- fx23 R16 (test_net_flow13.gd:376-377, bunkers 1 and 2): only the two picks changed. The scenario and the "both IFVs are in the link" check are kept.
  A25 spacing delayed the second IFV's entry by 64 ticks. OK, nothing hidden.
- Removed lines in test_portal_motion13 are the A21 ring numbers rewritten. The Leviathan checks now come from the measured body and cover more
  points. test_reload13 keeps the same check with a better message. I found no skipped, deleted or loosened check.

## NOT VERIFIED (not reached: stopped at the guard's nudge)
- Finding 4 and the three notes (read only).
- The sim-thread race of the view's write.
- fx21's fail-first (29 of 36 new tests fail on the old code): not rerun.
- A save and load while a lift rider is queued at the landing.
- A Workshop service bay with the hall gate.
- The real main-scene game (no screen or HUD run).
- View cost with network13 off. By reading, `scan` returns [] when off and `_update_ring` is skipped; the ring pieces are cached by key (cleared above 24 entries).

## Test run
`bash tests/run.sh --only=<all 17 test_*13 files>` in verify/game: `RESULT pass=250 fail=0 files=17 time_ms=556296` / `TESTS OK`, no script error
(evidence/s1/reva5-tests.log). The suite passes. None of its tests runs the view alongside a vehicle idle in the lane, which is why finding 1 slips through.
