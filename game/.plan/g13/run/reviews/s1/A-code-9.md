# A-code-9: G13 slice 1 code, determinism and save review (reva9)

Commit under review: 7cd30e7b in G13_Dev/verify/game. Changes since reva8 (d87088bf): 464a8466 (B-101), c7a7f01b (B-096, B-093, B-094),
7cd30e7b (B-098, B-099, B-100). `git diff --stat d87088bf 7cd30e7b`: art_catalog.gd +19, main.gd +4, under_floor_view.gd +77, trips13.gd +186 -54,
test_face_ease13.gd +204 (new), test_hd_build13.gd +104, test_trips13.gd +132. New rows: B-103, B-104, B-105 (B-102 was taken by ad18 meanwhile).

## Verdict: REJECT, for B-096 only (B-102, ad18's, confirmed by reading). B-098/B-099/B-100, B-093, B-094 and B-101: ACCEPT.

The B-098 redesign holds against the code: every wait site points down the class order, and no player-order case I built stalls (full link,
mixed queue with lift riders and arrivals, save/load mid make-way, two portals on one floor). hash5 and saves pass. Two latent or cosmetic
points (B-103, B-104) and one test gap (B-105) are not blocking.

## Runs (verify/game at 7cd30e7b)

| Check | Result | Evidence |
|---|---|---|
| hash5 (G13 off) | `HASH5 PASS (5/5)`: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37, all MATCH | evidence/s1/reva9-hash5.log |
| Targeted suite (13 files as briefed) | `RESULT pass=239 fail=0 files=13 time_ms=569165`, `TESTS OK`; no SCRIPT ERROR, leak or WorkerThreadPool line (grep count 0) | evidence/s1/reva9-tests.log |
| probe9 full (mine): link length 160, 4 arrivals B->A while A's two departures stand in A's lane (one at the eye, one 1.2 out) | link reached load 4 (`maxload=4`, "The link is full" shown 344-550 trip-ticks); all 6 trips finish: north arr_first t3527, same_tick t3110; west arr_first t2949, same_tick t3512; `refused=[]`, `errors=[]` (count_check every tick) | evidence/s1/reva9-probe9-full.log; tmp/reva9/probe9.gd |
| probe9 mixed (mine): 2 departures in A's eye area + 2 B2 lift riders + 2 arrivals from B, all sent the same tick | north done t1985, west t2105, `refused=[]`, `errors=[]` | evidence/s1/reva9-probe9-mixed.log |
| probe9 way_save (mine): test_b098 "two" stopped at the first make-way order, then save/load every 3 ticks beside an unsaved copy | north: `way_at=1515 saves=92 mismatch_at=[] done=1515/1515 errors=[]`; west: no make-way arises (the near one is at the eye, class 2) | evidence/s1/reva9-probe9.log |
| probe9 ports (mine): second portal on A's B1 at x0 6..12, link to a third bunker; lower-id vehicle at that eye, other stages at the first portal; both send orders | x0 6, 7, 10, 12: no portal can be built there; x0 8, 9: eye gap 5.00 / 6.00 > the two radii (3.02), so a vehicle of the other portal is never in the gate's circle; all done t1401 | evidence/s1/reva9-probe9.log |
| face9 (mine): B-096 view, G13 and G12 | view wrote no floor or unit field (var_to_str equal); 500 vehicles passing: `_face_goal` most=3, after=2; rewind clears; teleport 5 tiles shows the sim facing at once | evidence/s1/reva9-face9.log; tmp/reva9/face9.gd |
| dbg1 fail-first (read) | on d87088bf: test_b098 fails=15, test_b092 fails=4; test_b092 on the pre-B-092 gate (f09): fails=8; save test fails=1 (no make-way reached) | evidence/s1/dbg1-failfirst.log |

## 1. B-098: one order for every wait at a mouth (trips13.gd)

### Wait sites, as coded (class: 1 moving, 2 entering, 3 started, 4 queue)

| Site | Waiter | Waits for | Class of what it waits for |
|---|---|---|---|
| `_approach_step` :645 -> `_mouth_out_busy(at_eye=false)` :1333 | 3 (staging gate) | emerge at pid (MOUTH_WAIT_OUT); any vehicle in the circle with an order or a `pend` (MOVE/DRIVE); non-trip borer on a job (BORER_WAIT_OUT); non-trip stander (EYE: none left, `_lane_scan.idle` ran first and the circle lies inside the lane test); trip stander: same-pid `to_portal` within EYE_REACH (EYE) or any lower trip id (EYE); queued: skipped | 1; 1; external; -; 2 or 3 with lower id; - |
| `_tick_to_portal` :1132 -> `_mouth_out_busy(at_eye=true)` | 2 | emerge at pid only | 1 |
| `_tick_to_portal` :1136 link full | 2 | trips in the link (in_link/held/returning); arrivals at an end are `at_portal`, not counted | 1 (held: external cut/capture) |
| `_tick_to_portal` :1097-1102 blocked / lift power / enemy | 3 (not at eye) | the floor and lift systems | external |
| `_start_or_queue` :944, `_tick_queued` :955 -> `_drive_block` -> `_hall_block` :801 | 4 | trip vehicles with an order (incl. make-way, clear, to_bay) or `pend`; started `to_portal` (their whole run); queued standers with a smaller `_queue_key`; off-floor: riders / lower-key queued on other floors, lower-key arrivals in TRAFFIC | 1; 3; 4 smaller key; 1/3/4 smaller key |
| `_end_plan`/`_settle_plan` -> `_lane_busy` | 4 (arrival) | any vehicle in its lane; a queued departure there has key [A,0,id] < [A,1,A] | 1, 2, 3, or 4 smaller key |
| `_mouth_busy` :1303 | 4 (arrival) | entered/emerge, in-link vehicles near that end heading out, lower-id arrival in TRAFFIC at that end | 1; 4 with lower id (same key order) |
| `_hall_busy`, `_next_busy` -> `_hall_block` | 4 (arrival) | as the queued row | as above |

Every edge goes down a class or to a smaller id / key in the same class; keys `[rank, 0|1, id]` are a total order (id unique). Class 3 never
waits for 4: a queued stander is skipped (`continue` at :1354-1355) after `_make_way` (:644) gives it a drive. Class 2 waits only for class 1 or link
room. I found no wait that points up. The `_off_floor_claim` / `_queue_key` pair is consistent: a departure in an arrival's lane goes before that
arrival and the arrival yields to it, never the other way.

### Break attempts (player orders only)
- Full link with departures in the far lane (the design's "not covered" case): finishes in both wings and both send orders (table above). The
  link frees because arrivals become `at_portal` and `_link_load` counts only LINK_PHASES (:111-118).
- `blocked` floor order near the eye: same-floor orders cannot end `blocked`; Floor11 `_follow` erases the order when no path exists
  (understrike_floor11.gd:770-772); `blocked` is only for cross-floor routes (:745, :754). The make-way order is same-floor. See B-103 for what
  that erase does to the gate.
- Make-way drive that cannot reach its home bay: a taken bay does not stop it (floor vehicles do not collide; it overlaps). Unreachable home:
  not constructible with player orders (homes are hall bays at y 2.6 / x >= 8.5, outside the gate zone LANE_ZONE 0.5); latent, B-103.
- Higher-id started vehicle of another portal in the circle: does not count (:1356-1357); geometrically unreachable for north portals on one floor
  (eye gap >= 5.00, probe9 ports).
- Lift riders, three queued plus arrivals, save/load mid make-way: all finish, no mismatch (table).

### Determinism and saves
`_make_way` and `_queue_key` walk `_sorted(trips)`; `_hall_block` walks the floor's vehicle array in order. No new sys_state key: the make-way is
a unit order (`net13_clear` + `net13_way`), saved with the unit; keys are computed. probe9 way_save: 92 save/loads, no mismatch.
### A27
`_make_way` is called only from `_approach_step` (:644), which is called only from `_tick_to_portal`, which is called only from `tick` (grep over
the tree: no caller outside trips13.gd). It is not on `Trips13.PURE`. `_hall_block`, `_queue_key`, `_before`, `_portal_words` write nothing, so
`emerge_block` (on PURE_SIM_CALLS, test_portal_motion13:1500) stays pure. The view-calls test is in the suite run.
### Words (B-100)
True by the code's own definitions. MOUTH_WAIT_EYE now shows only for a standing trip vehicle (an entering one, or a lower-id one, which may be
at its staging point ~2.5 tiles out rather than "at the eye": minor wording, not filed). The queue words now follow the blocker at every
recheck, which flickers: B-104.
### Tests
- test_b098 (5 kinds x 2 wings) and the save test fail on d87088bf (dbg1-failfirst.log). test_b092 now asserts `at_eye` and true standing words and
  fails on the pre-B-092 gate (fails=8).
- The "driving across the hall" truth check is weak: B-105.

## 2. B-096 (under_floor_view.gd `_update_faces` / `_held_facing`)
- View only: reads `ufacing`, `ufp`, `sys_state.network13.trips`; writes only `_faces` and `_face_goal` (diff; face9 `wrote no floor/unit field: true`).
  hash5 PASS. Keyed by unit id; entries of vehicles not on the drawn floor are erased each update (face9: most=3 with 500 passing).
- Rewind/earlier load: cleared. Teleport > FACE_JUMP 3 tiles: shows the sim facing at once (face9). A load to a later tick into the same view
  keeps the old goal for about 10 ticks then turns (face9), but `main.gd load_from` rebuilds the MatchView (`_begin_world`), so it does not arise
  in play (read, not run).
- **Blocking: B-102 (ad18) confirmed by reading.** `_held_facing` resets `cand` and `since` whenever the raw heading differs from `cand` by more
  than FACE_SAME 0.1 rad, so a drive whose waypoint headings change more often than the hold time (1.25 x 45 degrees / turn_rate) never moves
  the goal: the hull is drawn crabbing until the vehicle stops. The design keys the hold on time and on heading equality, not on distance or
  on the path's overall direction. dbg2 owns it.
- The G13-off bunker view now eases vehicles (a G12 visual change). Sim, saves and replays are untouched (hash5, face9). Whether "G13 off
  behaves exactly as G12" covers the view is an ORCH question, not filed.

## 3. B-093, B-094, B-101
- B-093: `_ci = self` at the start of `_draw` (:1001); `_draw_floor_pass` still sets and resets it (:986, :997). Fixes the leaked state at the root
  of the symptom (the next draw). test_ci_is_the_view_at_the_start_of_draw fails before (fx47-failfirst.log). ACCEPT.
- B-094: `_ff_waited` sliced to the last 256 (:1682-1683). test_floor_hd13 reads ids of jobs it just ran (< 256), so its exactly-once check is not
  weakened. ACCEPT.
- B-101: `main.gd _exit_tree` calls `hd_flush` (waits and lands every running build); `hd_clear` waits and drops running builds, clears queue,
  `_hd_drawn` and `_hdf`; `hd_sprite` erases the drawn key when it builds a frame itself, so a bare `_hdf.clear()` (test_hd12/test_motion12) no
  longer blocks build ahead; `_hd_drawn` restarts past HD_DRAWN 4096. No production code clears `_hdf` by hand (grep: only art_catalog.gd:818 in
  `hd_clear`). Tests e, f, g and the stronger d. ACCEPT.

## 4. Changed assertions d87088bf..7cd30e7b (`git diff ... -- tests | grep '^-[^-]'`, 5 lines)
1. test_hd_build13 d: `check(hd_ahead_built > before or not started.is_empty(), ...)` replaced by three checks (builds running; every one landed;
   the counter rose by that many). Stronger; answers reva8's note.
2. test_trips13 `_hall_run`: `waited = r == A25_WAIT or r == A25_WAIT_PORTAL` -> `r in [A25_WAIT, A25_WAIT_PORTAL, A25_WAIT_FIRST,
   A25_WAIT_PORTAL_FIRST]`. The old word was split in two; same meaning. Not weaker.
3. A30_TRAFFIC: + "goes first across the hall" (portal form), mirroring `Trips13.TRAFFIC`. Not weaker.
4. `_b092_run`: the departing vehicle's target moved from the eye to half a tile across it, so in the north wing it really ends within EYE_REACH
   (B-099); the old staged-1.2 north case lives on in test_b098 "two". Paired with the new `at_eye` assert. Accepted.
5. `_b092_run` result dict: `standing_false` added. Additive.

## Findings

**F1 = B-102 (ad18, major, blocking): confirmed by reading.** under_floor_view.gd `_held_facing` (:564-588): the hold restarts on every heading
change > 0.1 rad, so a real turn along a multi-waypoint path is never followed while driving. Repro and evidence: ad18 LOG-01a-art12 F3
(tmp/ad18/leg2.png, leg3.png). Not re-run by me.

**F2 = B-103 (minor, latent; not reproduced).** trips13.gd `_approach_step` :644-645 with `_make_way` :1364-1384 and `_mouth_out_busy` :1350-1351.
`_make_way` gives the order and the gate looks in the same call, so a just-given make-way order always counts (MOUTH_WAIT_MOVE). If the stander's
home cannot be reached, Floor11 erases the order next tick (understrike_floor11.gd:770-772), `_make_way` gives it again, and the started vehicle
waits for ever while the queued one waits for its drive: a 2-cycle. dbg1-design "As built" says such a stander "stays standing; the gate does not
count it": the code does count it. Not reachable with the current floor geometry (homes are hall bays outside the gate zone; every path I ran
reached them). Fix idea: count a `net13_way` order only while its path is non-empty / the vehicle moved since it was given, or skip a stander whose
make-way order ended where it was given.

**F3 = B-104 (cosmetic, words).** trips13.gd `_tick_queued` :968 (`_say(w, trip, block)` at every recheck) with `_drive_block`'s drive/first
split. The queue words flip between "driving across the hall" and "goes first across the hall" as the blocker stops and starts: probe9 full north
arr_first, trip 83: 11 Waiting events, with 5-tick blips at t2148/2153, t2263/2268, t2438/2443 (reva9-probe9-full.log `P9 seq`). Each is a new
`Network13TripWaiting`; network_page13.alert replaces the line in place (key `trip:%d`), so no extra lines, but the text flickers. Fix idea: one
phrasing for a queue wait, or switch only after the blocker's state held for a few rechecks.

**F4 = B-105 (minor, test gap).** test_trips13 `_b098_run` (the `drove` loop, :2478-2491): "driving across the hall" counts as true if ANY vehicle on ANY floor
of either bunker had an order, or any trip had `pend`/`entered`, in the last 5 ticks. A false "driving" while an unrelated vehicle drives passes.
No test covers the full-link case (dbg1-design "Not covered"; probe9 full shows it finishes). Fix idea: check the vehicle the wait names (the
blocker of `_hall_block`) and add probe9's full-link case.

## NOT VERIFIED
- B-102 not re-run by me (ad18's evidence).
- The latent B-103 cycle was not produced (no player-order geometry found).
- A load in the real game rebuilding the bunker view (read from main.gd's comment and `_begin_world` call only).
- Two portals in different wings on one floor; Leviathan-size vehicles in the gate's circle.
- Full suite: ORCH runs it.
