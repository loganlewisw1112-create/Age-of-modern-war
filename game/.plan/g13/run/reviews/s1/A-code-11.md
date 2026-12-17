# A-code-11: G13 slice 1, B-103/B-104/B-105 re-review (reva11)

Commit under review: b2437bf3 in G13_Dev/verify/game (detached). Diff `git diff e8fe5b78..b2437bf3`: sim/systems/trips13.gd +51 -12,
tests/test_trips13.gd +233 -0 (fx51). Read first: CONTRACTS A27, A36; handoff/dbg1-design.md; reviews/s1/A-code-9.md F2-F4; BUGS B-103..B-105;
handoff/fx51.json. New row: B-112 (minor test gap, not blocking).

## Verdict: ACCEPT (B-103, B-104, B-105)

The A36 order is unchanged and still total: the change adds no wait edge, it only narrows what the class-3 gate counts and stops the
make-way give/erase loop. `wdrive` is saved, loaded and erased correctly (3,008 save/loads in three runs, 69 of them with `wdrive` present, no hash mismatch).
The B-104 damping is one-sided and every word stays true. The B-103 fence is a fair stand-in for the north wing, but the test would also
pass on a cancelled trip (B-112, minor, not blocking).

## Runs (verify/game at b2437bf3)

| Check | Result | Evidence |
|---|---|---|
| hash5 (G13 off) | `HASH5 PASS (5/5)`: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37, all MATCH (hash5.sh from wt's run folder, by absolute path: it is not in verify) | evidence/s1/reva11-hash5.log |
| Targeted tests: test_trips13, test_portal13, test_links13, test_net_flow13, test_practice13, test_reload13 (all six exist) | `RESULT pass=127 fail=0 files=6 time_ms=599627`, `TESTS OK`; `grep -c 'SCRIPT ERROR\|leak\|WorkerThreadPool'` = 0. New tests PASS: test_b103 x2, test_b104 (36162 ms), test_b105 (38206 ms) | evidence/s1/reva11-tests.log |
| probe9, all modes (reva9's tmp/reva9/probe9.gd, unchanged), APPDATA = tmp/reva11/appdata | full north arr_first done t3527 maxload 4; north same_tick t3110; west arr_first t2949; west same_tick t3512; mixed north t1985, west t2105; all `refused=[]`, `errors=[]`. way_save north `way_at=1515 saves=92 mismatch_at=[] done=1515/1515 errors=[]`; west: no make-way reached (as at 7cd30e7b). ports x2 8/9: done t1401, `ifv_in_circle=false`; 6, 7, 10, 12: no second portal. Same done ticks as reva9 at 7cd30e7b | evidence/s1/reva11-probe9.log |
| probe11 wsave (mine): probe9 "full" link; at the first `wdrive` an unsaved copy is split off; the copy is saved and loaded every 2 ticks; hashes compared every tick | north arr_first: `first_wdrive=1633 saves=946 saves_with_wdrive=24 mismatch=[] stale=[] done=3527/3527`; north same_tick: `first_wdrive=1236 saves=937 saves_with_wdrive=25 mismatch=[] done=3110/3110`; west same_tick: `first_wdrive=1261 saves=1125 saves_with_wdrive=20 mismatch=[] done=3512/3512`; west arr_first: no `wdrive` arises (done 2949). `max_wdrive=2` everywhere; `wdrive` never lost by a load and never left on an unqueued trip | evidence/s1/reva11-probe11.log; tmp/reva11/probe11.gd |
| probe11 words (same runs, on the unsaved world) | queue word changes 10 / 12 / 9; "driving" shown <= 5 ticks before it changed: 1 per run; "goes first" shown <= 5 ticks: 0; portal-word changes 0 / 1 / 0, no portal blips. "driving" shown while `_drive_blocker` names nothing: 4 / 7 / 7 ticks, all within the 5-tick recheck lag | evidence/s1/reva11-probe11.log |
| probe11 b103 (mine): test `_b103_run` both wings, with how each trip ended | north: `no_path=true first_out=1294 stuck=0 way_orders=0 done_at=1545`, no Network13TripEnded (both arrived). west: `no_path=true first_out=-1`, trip 74 `cancelled 'The vehicle cannot reach its turning point in front of the portal on B1: the way there is blocked.'` at t1201, `done_at=1376` | evidence/s1/reva11-probe11.log |
| Removed test lines | `git diff e8fe5b78..b2437bf3 -- tests \| grep '^-[^-]'`: no output (0 lines) | command run in verify/game |
| Saves stayed out of the owner's folder | `reva11-wd.sav.bak`, `reva9-way.sav.bak` in tmp/reva11/appdata/Godot/app_userdata/RTS- Age of Modern War; 0 reva11 files in the real folder | `ls` of both |

## 1. A36 order (trips13.gd)

- **`_drives`** (:1391-1395), used only by `_mouth_out_busy` (:1378). It narrows the class-3 gate: a queued stander whose make-way order is
  planned and has an empty path no longer counts as moving. It then falls to the `queued` skip (:1382), the same as any queued stander, so
  "started never waits for queued" still holds. No new edge. The branch is in practice unreachable: Floor11 `_follow` erases a same-floor
  order in the same call where its path comes back empty (understrike_floor11.gd:768-773) or the walk ends (:774-775). So a `net13_way`
  order with phase "final" and an empty path is never there for the gate to see. It is harmless belt and braces.
- **`_make_way` pre-check** (:1418-1420): `Floor11.find_path(floor, at, home, is_vehicle)` uses exactly the call `_follow` makes when it
  plans (:769, from `unit.ufp` to `order.target`, same vehicle flag). An order is therefore given only when the floor will keep it, and the
  B-103 give/erase 2-cycle is gone. If the grid changes between the check and the plan, the floor erases the order once and the next tick's
  check skips the vehicle, so the system corrects itself.
- **Stander that cannot make way.** It is not counted, so the started vehicle drives on to the eye and through it (floor vehicles do not
  collide; dbg1-design "As built"). The stander's own wait (`_drive_block`) is for that class-3 drive and ends when the drive does. After
  that, its own drive either goes or `_stopped_short` ends the trip with a plain reason. Nothing waits forever (probe11 b103:
  north `stuck=0`, both arrive; west, the started trip ends with a plain reason). It does not block anything forever.
- **`find_path` cost and determinism.** It is called only for a queued stander with no order inside the gate's circle, on a tick when
  `_approach_step` is past the turn. With a path, the order is given and later ticks skip that vehicle (`uorder` not empty, :1415). With no
  path, the gate does not count it and the started vehicle leaves that tick unless something else holds it. Repeat calls are bounded by
  that other hold, so there is no path call every tick for every trip in the normal case. `find_path` is a BFS with a fixed neighbour
  order over a grid built fresh on each call (understrike_floor11.gd:166-167, 216-264). It writes nothing. `_make_way` runs from the tick
  only (A27).
- **`_hall_find` / `_drive_blocker`** (:807-840, :915-927): a straight refactor. `kind` is computed exactly as before, `vid` is added, and
  `_hall_block`/`_drive_block` map it to the same strings. Both are pure.
- **Residual, latent, not filed.** The pre-check proves the home can be reached, not that it lies outside the gate's circle. A home inside
  the circle would bring the loop back: the order would end at once and be given again, and the gate would count it every tick. That cannot
  happen: homes are hall bays at least 2.6 tiles from the wall, and `find_path` ends at the home or at a cell centre, which is at least 0.5
  along `out`, never below LANE_ZONE 0.5.

## 2. Determinism and saves (`wdrive`)

- Written only in `_steady_words` (:987-996), which is called only from `_tick_queued` (:981), on the tick. `wdrive` is erased when the
  queue wait ends (:977), when the words or reason change (:989), and when it reaches WORDS_HOLD (:993). `_end` removes the whole trip.
  `_start_or_queue` (:960) does not erase `wdrive`, but it is called only at trip start (:462) and on the re-route at the eye (:1153). Neither
  happens on a queued trip that holds `wdrive`, and probe11 found `stale=[]`.
- The key is saved through `var_to_bytes(world.to_dict())` (save_system.gd:7) and is part of `state_hash` (world.gd:1221-1224). probe11
  wsave saved and loaded while it was present (69 such loads over three runs), and the loaded world matched the unsaved copy at every
  tick. G13 off: hash5 PASS.
- `reason` drives logic only through TRAFFIC (portal words, :736) and the recheck interval (:1090). HALL_WAIT and HALL_WAIT_FIRST are in
  neither, so the damping changes the words only, never what waits.

## 3. Words (B-104)

- Both words stay true. "Goes first across the hall" is true whether the blocker stands or drives, since it does go first. "Driving
  across the hall" shows only after the blocker has been seen driving at 3 rechecks in a row, and it drops to "goes first" at the first
  recheck that sees it stand.
- What is left is one-sided. A "driving" word can still last a single recheck (5 ticks) when the blocker stops right after the third
  sighting. probe11 found 1 such blip per run. In probe9 west same_tick, trip 83 went `t1493 goes first`, `t1508 driving`, `t1513 goes
  first`. The rate is bounded: at most one "driving" blip per 20 ticks per trip, against 5-tick blips in both directions before
  (reva9: 3 pairs on one trip). "Goes first" blips: 0.
- **Judgement: acceptable.** Damping the other way would show "driving" while nothing drives, which is false. test_b104 checks only the
  first-to-driving direction. That matches the design but does not guard the remaining blip.

## 4. Tests

- **Removed or changed assertions:** none. `git diff e8fe5b78..b2437bf3 -- tests | grep '^-[^-]'` prints nothing. The only change to an
  existing test is an added `elif` in `_b098_run` (the named-blocker check); the old `drove` check stays.
- **B-103 fence (`_wall_in`, test :2564-2576).** It is an honest stand-in for the cycle, not for real geometry. It builds four hand-placed
  finished stair works round the stander (with marker key `fx51`), which no player order builds. What it creates is exactly the condition
  under which the floor erases a same-floor order, `find_path == []` (`no_path=true` in both wings). It fails first at e8fe5b78 with
  `stuck 2445 ticks` (evidence/s1/fx51-failfirst.log). In the north wing the started vehicle really arrives (probe11). The test's
  pass/fail reading is weak, though: B-112, F1.
- **B-105 named-blocker check.** It takes the vehicle from the sim's own `_drive_blocker` and re-derives "drives" from the same condition
  `_hall_find` uses (order or `pend`). So it guards how stale the words are (within HALL_RECHECK) and that the named vehicle drives, but
  not whether `_hall_find` picked the right vehicle by geometry. Its fail-first at e8fe5b78 (606/294/766 false) comes only from the
  function being missing (`vid -1`), not from a real false word. It is acceptable as a regression guard and is what A-code-9 F4 asked for.
  It is not an independent truth check.
- **test_b103_a_make_way_order_counts_only_while_it_moves** checks `_drives` on hand-made dictionaries only. The floor never produces the
  "dead" state (section 1), so this tests the guard, not a reachable path.
- **B-105 full-link test**: it covers dbg1-design's "Not covered" case in both wings and both send orders, and asserts max load >= 4 in
  arr_first. It agrees with probe9 full.

## Findings

**F1 = B-112 (minor, test gap, not blocking).** test_trips13 `_b103_run` :2611-2613 sets `first_out` when the started trip leaves
to_portal *or when its trip is gone*. `done_at` is set when no trip is left. test_b103 :2634-2635 reads these as "left the hall" and
"finished", so a cancelled trip passes. The same fixture in the west wing cancels the started trip (t1201, "the way there is blocked") and
still returns `done_at=1376` (probe11 b103 west). The test runs north only, where both trips arrive, so today's pass is true. Fix: assert
two Network13TripArrived and no "cancelled" Network13TripEnded.

**F2 (note, no row).** `_drives`' dead-path branch (:1392-1394) cannot be reached with today's Floor11 (section 1). It is harmless.
Keep it or drop it; either is fine.

**F3 (note, no row).** The one-sided B-104 damping leaves at most one 5-tick "driving" blip per 20 ticks per trip (section 3). Every word
stays true. Accepted.

**F4 (note, no row).** The B-105 check is self-referential: it uses the sim's `_drive_blocker` (section 4). It catches stale words, not a
wrong pick by `_hall_find`.

## NOT VERIFIED
- I did not count how many `find_path` calls `_make_way` makes per tick (no instrumentation). The bound above comes from reading the code.
- The home-inside-the-circle loop (section 1, residual) was argued from the bay and cell-centre geometry, not built.
- No independent geometric check that `_hall_find` names the right vehicle (F4).
- The words were not looked at in the real bunker view or network page. Only the sim events were checked.
- Full suite: ORCH runs it.
