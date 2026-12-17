# A-code-7: G13 slice 1 code, determinism and save review (reva7)

Commit under review: f09a8a6a in G13_Dev/verify (detached, clean). Changes since reva6 (74ee89da): 8b77bf55 (art tools only), 49846fb4 (B-084, B-085),
f09a8a6a (B-083, B-086). `git diff --stat 74ee89da f09a8a6a -- game/sim game/presentation game/tests game/tools`: 7 files, +331 -77.
Run cut short by a guard nudge at call 34; see NOT VERIFIED.

## Verdict: REJECT (F1: the B-085 fix adds a permanent stall, reproduced with player orders only)

B-083, B-084 and B-086 hold up. Determinism, saves and hash5 pass.

## Runs (verify/game at f09a8a6a)

| Check | Result | Evidence |
|---|---|---|
| hash5 (G13 off) | `HASH5 PASS (5/5)`: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37, all MATCH | evidence/s1/reva7-hash5.log |
| Targeted suite (13 files incl. test_borers12, the G12 bunker-view test) | `RESULT pass=255 fail=0 files=13 time_ms=589582`, `TESTS OK` | evidence/s1/reva7-tests.log |
| Save/load probe (reva6's, extended), APPDATA tmp/reva7/appdata (user_dir printed there) | hall5, bore_north, bore_west: `same_seed_twice=true saves=112 save_load_mismatch_at=[]`; hall5 all trips done at t607, count_check empty | evidence/s1/reva7-probe-save.log; tmp/reva7/probe_save.gd |
| B-085 waiting at the eye (north, west) | alone: `waited=26 entered_during_emerge=[] save_load_mismatch_at=[]` (58 / 67 saves every 3 ticks through the wait); lift rider sent the same tick: all done t510 / t585; cancel and floor order at the 5th waiting tick: trip ends, all done; same_seed_twice=true in all | same log |
| Idle vehicle beside the eye (player orders only) | west: departure at the eye never goes: `trips_done_at=-1 ... left=["to_portal/final/Waiting: a vehicle is coming out of the portal."]` for 1500 ticks (F1) | evidence/s1/reva7-probe-idle.log; tmp/reva7/probe_idle.gd |

The probe's "bay" variant (second departure from a B1 bay) failed in my harness: B1 had no room to park the extra IFV (`placed_at=-1`, SCRIPT ERROR in my hook). That
is my probe's fault, not the game's; `PROBE DONE fails=2` counts only those two. The lift variant covers a second departure.

## 1. B-084: restored. test_trips13.gd:1761-1772 steps until 1500 ticks after the trip list empties (max 4500), in both branches, and asserts
`gone_at >= 0 and w.tick - gone_at >= 1500` before `check_eq(errors, [])`. count_check runs every tick in `_step`. Passes in the suite.

## 2. B-085: trips13.gd:1067-1070, `_mouth_out_busy` before `_enter`
- Deterministic: `_mouth_out_busy` iterates `_sorted(net.trips)` and the floor's vehicle array; no new state; saves through the wait round-trip (probe).
- Arrival + departure at the eye: waits for the emerge, then goes (test_b085 and probe, north and west).
- Lift start while it waits, cancel while it waits, floor order while it waits, save/load while it waits: all fine (probe).
- PURE lists: `_mouth_out_busy` is not on Trips13.PURE and the view does not call it; it writes nothing. The lists stay true.
- **But it deadlocks with an idle vehicle beside the eye (F1).**

## 3. B-083: safe by reading and by test
- The worker reads job.src/size/scale and writes only `job.res.image` / `job.res.out_size`, keys pre-filled in `_ff_job` (under_floor_view.gd:1442), so no
  container changes size across threads. The job dict gets `id` before `add_task` (:1607) and is not changed after.
- Task ids live in `_ff_tasks` (main thread). Every task is waited exactly once in `_ff_wait` (:1615): either in `_pump_floor_frames` after
  `is_task_completed`, then removed from `_ff_running`, or in `_ff_stop` (close at :182, NOTIFICATION_PREDELETE at :188), which then clears the list.
- Leaving the floor (`set_floor`, :209) keeps running jobs in `_ff_running`; they are waited later by the pump or `_ff_stop`. No job is dropped unwaited.
- test_floor_frame_jobs_share_nothing_the_worker_resizes_and_every_task_is_waited_once passes. Minor note F3.

## 4. B-086: floor layer and `_ci`
- Moved to `_floor_layer` (show_behind_parent, before `_glows`): BG rect, `_draw_rock`, `_draw_floor` (incl. lift pit, stairs props via `_sprite`, dig
  blueprint/hover cells via `_fill_cell`/`_outline_cell`), `_draw_markings`, `_draw_dig_marks`, `_draw_portals` (portal ground decals), `_draw_deepening`.
  These were all drawn first before; they are ground. No bare `draw_*` is left in those helpers (grep of each function body).
- Stays on the view: lips, orders, objects, units, walls, props. Route lines now draw over the pools instead of under them: a UI line, acceptable.
- Child layer inherits the view's transform, texture filter (NEAREST) and modulate; the view sets no self_modulate or material, so G12 mode draws the
  same apart from the pools now being under units, walls and props. test_borers12 passes. Pixel equality in G12 NOT VERIFIED (headless).
- A27: the layer only reads `current_floor()`, `_tiles`, `_dig`; no sim call added.
- `_ci` is restored at the end of `_draw_floor_pass`; there is no early return between set and reset. After a script error inside the pass it stays on
  the layer (F2).

## 5. Changed assertions 74ee89da..f09a8a6a
The only removed test lines (`git diff ... -- game/tests | grep '^-'`): `for i in 3000:` and `if ...trips.is_empty():` in test_trips13 `_after_destroy`,
replaced by the B-084 loop with a new assert. Stronger. Everything else is additions: test_b085 (north, west), two test_floor_hd13 tests (B-083, B-086).
No weakened or changed expectation.

## Findings

**F1 (major, blocking: regression, permanent stall).** sim/systems/trips13.gd:1067-1070.
- **What:** the new gate calls `_mouth_out_busy` for a departure already at the eye, but not the idle-vehicle send that `_approach_step` does first
  (:640-641, `_lane_scan(...).idle` -> `_send_clear`). `_mouth_out_busy` also returns MOUTH_WAIT_OUT for any vehicle standing within the two body
  radii of the eye in the chamber. An idle vehicle there never moves, so the departure waits forever, with words that are false ("a vehicle is coming
  out of the portal" while nothing is). At 74ee89da this departure went straight in.
- **Reproduce:** tmp/reva7/probe_idle.gd. West wing (`_west_pair`), player floor orders only: IFV A to the eye (stops at d 1.04), then IFV B to the eye
  (stops at d 0.00), then send B. Result: `IDLE west gap=1.2 sent; trips_done_at=-1 ... "Waiting: a vehicle is coming out of the portal.": 1500`; same at
  gap 1.6. In the north wing a player order stops 1.2 tiles short of the eye (outside EYE_REACH), so the trip stages and `_approach_step` sends the idle
  one home; it went in all three gaps there.
- **Fix idea:** in `_tick_to_portal`, run the same `_lane_scan` idle send before the gate (or apply only the emerge part of `_mouth_out_busy` there), and
  give a standing vehicle its own words. Add a test: a vehicle at the eye with an idle one beside it, sent, goes within N ticks.
- New row B-092.

**F2 (minor: robustness, read only).** presentation/view/under_floor_view.gd `_draw_floor_pass` (the hunk at :921-937).
- `_ci = _floor_layer` at the start, `_ci = self` at the end. A script error in any floor helper aborts the function and leaves `_ci` on the layer. The
  view's own `_draw` then routes `_sprite`/`_fill_cell`/`_outline_cell` to the layer outside its draw, so those draws fail too until the next pass.
- **Fix idea:** also set `_ci = self` at the start of `_draw()`. Not reproduced. New row B-093.

**F3 (cosmetic).** under_floor_view.gd:132 and :1618. `_ff_waited` (kept for the test) gets one int per finished rebuild and is never cleared, so it
grows for the whole session. Small, but unbounded. Clear it in `_ff_stop` or keep only a count. New row B-094.

## NOT VERIFIED
- G12 pixel equality of the bunker view (headless has no pixels); by reading only, plus test_borers12 passing.
- F2 not reproduced. F1 reproduced only in the west wing.
- A second departure from a B1 bay during the B-085 wait (my probe could not park it; the lift rider case passed).
- Visual check of the light pools in a film; the art tool changes (8b77bf55) were not reviewed (art reviewer's).
- Full suite: ORCH runs it.
