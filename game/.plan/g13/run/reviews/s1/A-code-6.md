# A-code-6: G13 slice 1 code, determinism and save review (reva6)

Commit under review: 74ee89da (branch g13-s1), detached in G13_Dev/verify. Changes since reva5 (ca33433b): 5d3fcbf5, efc31ccf, 774a93c3, b97270b9, 74ee89da
(`git diff ca33433b 74ee89da -- game/sim game/presentation game/tests`: 13 files, +2681 -254).

## Verdict: REJECT (one blocking finding, F1: a weakened check; a one-line fix)

Everything else holds up. The sim is deterministic, saves round-trip and the view only reads. Fix F1 and this is an ACCEPT with minor notes.

## Runs (all in verify/game at 74ee89da)

| Check | Result | Evidence |
|---|---|---|
| hash5 (G13 off, five seeds) | `HASH5 PASS (5/5)`: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37, all MATCH | evidence/s1/reva6-hash5.log |
| Targeted suite (12 files) | `RESULT pass=235 fail=0 files=12 time_ms=587669`, `TESTS OK` | evidence/s1/reva6-tests.log |
| G13 on, same match twice (my probe) | `same_seed_twice=true`, every tick's hash equal over 3000 ticks, for hall5, bore_north and bore_west | evidence/s1/reva6-probe-save.log |
| Save/load mid-trip and mid-bore (my probe, 112 saves per scenario, copy run 60 ticks, hash compared at load and 60 ticks on) | `save_load_mismatch_at=[]` in all three scenarios. hall5 = 5 trips at once: two lift riders (A29), a Badger, two arrivals the other way through the same mouth (A28, A30). bore_north/bore_west = a Leviathan Connect from park through the B-081 eye drive, bore and open, north wing and west wing. | evidence/s1/reva6-probe-save.log; script tmp/reva6/probe_save.gd |
| B-080 worker pattern stress (900k jobs) | `missing_task=0 missing_image=0` x3, no crash | evidence/s1/reva6-race.log; tmp/reva6/raceproj/race.gd |

APPDATA for the probe was tmp/reva6/appdata; the save landed there (`Godot/` folder present).

## A27: the view only reads. Holds (by reading, plus test_a27 in the suite)

- Calls from presentation (grep `(Trips13|Links13)\.name(`):
  - Trips13: emerge_block, find_route, portal_zone, exit_angle, half_len, run_tiles, drive_ticks, turn_rate, _bays, _end_at, _lane_count, _last_portal, _lift_ok.
  - Links13: eye, arriving, route, usable.
  - Every one is on Trips13.PURE (trips13.gd:731) or Links13.PURE (links13.gd:574).
  - No indirect `.call("…")` on a sim script in the three view files.
- I read the call tree of emerge_block. It writes nothing:
  - _end_plan (trips13.gd:1308) and _settle_plan (:1396).
  - _lane_scan (:1166), which only collects the idle list; the sending is in _prepare_mouth (:1208) and _approach_step (:645), both sim tick only.
  - _mouth_busy (:1234), _hall_busy, _hall_conflict, _off_floor_claim, _claim, _next_busy, _pick_bay, _bay_possible, _hold_ok.
  - Floor11.find_path/_grid (understrike_floor11.gd:166, :219), U._floor, Network13.busy and trip_of.
  - `_net` is a plain read of `w.sys_state[KEY]` and creates nothing.
- The private helpers on PURE also read only: _bays, _lift_ok, _end_at, _last_portal (:276), _lane_count (:411).
- links13 `_eye_path` (links13.gd:256):
  - It is not on Links13.PURE, and presentation does not call it.
  - It is read-only by reading: _portal_floor, eye, floor_of, approach_point and find_path, then an append to its own local array.
- Worker threads (under_floor_view.gd):
  - `_ff_job` (:1415) copies the image on the main thread.
  - `_ff_work` (:1423) and `_reduce_solid` (:1457) touch only that copy and the job dict.
  - `_ff_keep` (:1442) makes the texture on the main thread.
  - No world, node or renderer object is touched on a worker. The bytes are deterministic.
  - Which frames sit in the 400-frame cache, and so when a stand-in is drawn, depends on completion order. That is presentation timing only. See F2 for the shared dict.

## A28 to A33, B-070, B-081: implemented as ruled. Probes and tests pass. One gap found (F3).

## Test expectations changed between ca33433b and 74ee89da

| # | Where | Change | Judgement |
|---|---|---|---|
| 1 | test_orders13.gd:937-944 | `#id` checks replaced by name checks, plus `not m.contains("#")` and one "Not sent: name." each | Ruled (B-072). Stricter. |
| 2 | test_portal_motion13.gd (SIM_GATES test removed) | Replaced by `test_the_views_call_only_pure_sim_functions` (:1500, PURE_SIM_CALLS incl. Network13) and test_trips13 `test_a27_presentation_calls_only_pure_sim_functions` (:2208) | Ruled (A27). Stronger. |
| 3 | test_trips13.gd `_after_destroy`, "a destroyed" branch (:1772-1789) | Old expectation (Leviathan waits "no free bay", owner moves the IFV by hand) replaced by: it arrives in its held bays, hold never lost, never waits for a bay, IFV back on B2 | Ruled (A29, B-067). |
| 4 | test_trips13.gd `_after_destroy` loop (:1761-1767) | `for i in 1500` with count_check every tick becomes `for i in 3000 … if trips.is_empty(): break` | **Weakened** for "b destroyed" (F1). |
| 5 | test_trips13.gd test_a_reserved_bay_taken… (:1826-1829) | count_check errors filtered for "bays of parked vehicles"; asserts that flag appears and that count_check is empty at the end | Ruled (A31). |
| 6 | test_trips13.gd `_five` (:1697) | Badger park at 700 becomes "until": 1500 (parks at the first tick with a free bay); `refused == []` kept | Explained (A29: riders now wait in their bays, so B1 is full at 700). Not weakened; no A-number (F4). |
| 7 | test_net_flow13.gd:381-385 | Both r16 senders leave from B1 (borer removed) instead of B2 | Explained (A29 in the comment). The test's subject, the cut and the save, is unchanged; lift-rider coverage leaves this test (F4). |
| 8 | test_links13.gd `_scene(x0 := 7)` | Parameterised, same default | Neutral. |

The rest of the test diff is additions (A27 to A30, B-070 per column with min(0.25, best) - 0.02 as A33 says, B-081, test_floor_hd13, test_hud13).

## Findings

**F1 (blocking: weakened check).** test_trips13.gd:1761-1767, `_after_destroy`.
- **What:** the count_check loop now breaks as soon as `trips.is_empty()`. In the "b destroyed" case both trips are lost with the bunker at once, so count_check now runs about 1 tick after the loss. Before, it ran 1500 ticks.
- **Why it matters:** count_check catches late faults that only show after the trips are gone: holds left on floors, portal/link disagreement, stranded drives. No ruling covers this change.
- **Fix:** keep stepping a fixed number of ticks after the trips are gone (or don't break in the "b" branch).
- **Reproduce:** read the diff hunk `@@ -1746,11 +1751,20 @@` of `git -C verify diff ca33433b 74ee89da -- game/tests/test_trips13.gd`.
- **NOT VERIFIED:** whether count_check would flag anything in those 1500 ticks.
- New row B-084.

**F2 (minor: thread safety, not reproduced).** under_floor_view.gd:1583 and :1423-1439.
- **What:** the main thread inserts `job["task"]` after `add_task` has already started `_ff_work` on the same Dictionary. On later frames it reads `job.task` while the worker inserts `job["image"]` and `job["out_size"]`.
- **Why it matters:** Godot's thread-safety rules allow element reads and writes from several threads but require a lock for anything that changes a container's size. A rehash during a read could crash the game or lose a key. A lost "image" would cache the raw source, and the B-077 ghost would return for that frame.
- **Reproduce:** the stress probe (tmp/reva6/raceproj/race.gd, same pattern) did not reproduce it in 900k jobs (evidence/s1/reva6-race.log).
- **Fix:** give the worker its own result dict, created before add_task and read only after `is_task_completed`, and keep the task id outside the job dict.
- New row B-083.

**F3 (minor: suspected, read only).** trips13.gd:539-543 with :1090.
- **What:** a departure whose vehicle already stands within EYE_REACH (0.75) of the eye gets stage "final" and goes straight to `_enter`. It never passes `_mouth_out_busy` (called only in `_approach_step`, :646), and `_enter` does not check for a trip with `emerge` at that portal.
- **When:** the lane gate makes this unlikely, because an arrival does not start to emerge with a vehicle in the lane. But a vehicle the player moves to the eye during an arrival's emerge drive and then sends would go into the mouth through the emerging vehicle. That is A28 ("does not drive … into the eye while another is coming out").
- **Not reproduced.** A test would: start an emerge, place an idle IFV at the eye, send it, and expect it to wait.
- New row B-085.

**F4 (cosmetic: ruling wanted).**
- Expectation changes 6 and 7 above are fixture changes that A29 explains in comments, with no A-number. ORCH should rule them.
- There are two independent pure lists: Trips13.PURE/Links13.PURE in the sim, and the test-held PURE_SIM_CALLS (test_portal_motion13.gd:1500), which also covers Network13, a class with no PURE constant of its own. They can drift. One source would be safer.

## Faction rules and dead buttons (network_page13.gd)

- The only change is B-072: `selected_vehicles` names carry no id (:560), and `count_names` (:624) gives "2 IFVs, Atlas".
- Names are used only in messages (:594, :601, :670, :699-723), so dropping the id merges nothing.
- No faction gate or button state changed. The greyed-button reason checks (test_hud13) pass in the suite.

## NOT VERIFIED

- That the dropped 1500 ticks of count_check (F1) would have found anything.
- F2 crashing in play: not reproduced.
- F3: read only.
- The view's drawn turn for B-070, and the art fixes (B-074, B-075, B-077 to B-079): not visually checked by me.
- The full suite: ORCH runs it.
- Performance numbers for B-080: not measured by me.
