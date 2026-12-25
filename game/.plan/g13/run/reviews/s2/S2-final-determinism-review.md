VERDICT: REJECT

# S2 final determinism, save and speed review (c27f9bf19..112167bd9; fix rounds 23 and 24)

Reviewer: revb21 (Opus 5.6). I built none of it. All runs used `git archive` copies in scratchpad/b21, one Godot at a time. The worktree HEAD has since moved to 65f7aa360; `git diff --stat 112167bd9..HEAD -- game/sim` is empty, so the sim judged here is still the sim at that commit.

There is one blocking finding, B-328: with the bunker view open in the real, threaded game, the view's query steers the sim. Everything else that ran passed. The next review has to repeat the thread checks (1a, 1b), hash5, and the save checks on the fixed code.

| # | Check | Result | Evidence (RUN/evidence/s2/) |
|---|---|---|---|
| 1a | The sim never reads the query's cache or flag, real match (practice13_s2, sim thread on as shipped, bunker view open, speed 4, headless, about 4 minutes) | **FAIL**: `asked=13967 asked_while_sim_runs=12780 sim_looks=978 sim_looks_while_asking=55` | revb21-race-game.log (55 RACE HIT lines) |
| 1b | Same hash with the query running beside a worker step as without (stress: asks without pause) | **FAIL**: 3 of 3 completed runs differ (273, 273 and 140 of 460 ticks); run 2 ends DIFFERENT; the process then crashed, rc 139 (signal 11), in the main thread's query | revb21-r24-one.log |
| 1c | `asking` true in one chosen step only | **FAIL**: at step 140 it changes 13 ticks of the hash, end SAME (1 of 26 steps tried) | revb21-r24-one.log |
| 1d | Asked between steps only (single thread) | PASS: SAME at every tick, 12 convoys and the practice match | revb21-r24-chain.log, revb21-r24-view.log |
| 2 | hash5, G13 off | PASS: `HASH5 PASS (5/5)` | revb21-hash5.log |
| 3 | Old slice 2 saves (9c3ebf765, 789471bdb, 85ee7c6af, 6d55fc29e, 12e335235) | PASS: `19 targets, 0 fail`, all `resave_typed=SAME` | revb21-oldsaves.log |
| 3a | c27f9bf19 saves, trips under way (to portal, in link, lift, to bay) | PASS: `7 targets, 0 fail` | revb21-oldsaves27.log |
| 3b | G12 (979f0fbd), slice 1 (74999cb9e, G13 on) and c27f9bf19 matches saved at t1500/t1560, 800 ticks more | PASS: loaded on 112167bd9 they reach the same end hash as on their own build. No trip was running in these saves | revb21-oldsv.log |
| 4 | Save, load and run on, probe20's targets | PASS for the 39 reached. C, W, X and the old Z16 set-up were not reached (see below) | revb21-saveload.log |
| 5 | Round 24 targets | PASS: all reached scenes SAME, typed equal at save and end (list below) | revb21-r24-targets.log, revb21-r24-more.log |
| 5a | **Z16**, a carrier trip whose bay is blocked | PASS, reached twice: a hull driving to the bay (t1564) and one standing on it (t1556); SAME for 1500 ticks, trip ended | revb21-r24-z16.log |
| 5b | Two convoys head on, 12 mixes, saved and loaded every 7 ticks | PASS: SAME at every tick, 160 to 261 loads each | revb21-r24-chain.log |
| 6 | Same seed twice | PASS: end hashes of 5 cases identical, none moved since revb20; practice match 4000 ticks SAME at every tick | revb21-endhash.log, revb21-r24-view.log |
| 7 | View, network page, freight page and card functions asked every tick against never | PASS on one thread: 31245 asks, SAME at every tick. FAILS when threaded (1a, 1b) | revb21-r24-view.log |
| 8 | Save and replay tests (test_save, save13, save13s2, replay12, replay13, portal_load13) | PASS: `RESULT pass=38 fail=0 files=6` | revb21-saves-tests.log |
| 8a | PLAY_G13_S2 recorded and replayed (test_practice13s2::test_a5), the query test, test_repair13s2 | PASS: `RESULT pass=4 fail=0 files=3`. Steps run on one thread, no view open | revb21-a5.log |
| 9 | B-308 repair timing | PASS: G13 off and on equal G12 (t224 hp 225.0, t225 hp 225.45); c27f9bf19 was one tick early. The test ends in a deliberate failed check to print its numbers | revb21-repair-timing.log |
| 10 | Work counted, no timing | PASS for G13 off (none of the 19 counted functions called) and G13 on with no trip (same as before). Heavier during convoys (finding 2) | revb21-work.log |

Round 24 scenes in row 5:
- A vehicle standing for another, and one with its own reason kept under the stand (`stood13`, `block_was13`): both are in the save of Z22b x0 8.
- Making way (Z22, Z23b), backing off (Z22b, two scenes), stepping aside (Z26b, two scenes).
- A vehicle on Hold named as the blocker: arrival (Z23) and departure (Z26c), with `shut13` and `hull13` in the save.
- A vehicle queued for a repair bay: shop full, bay covered, driving in (Z24a to c).
- A full floor's dig ending while two vehicles move off (Z25). The fit-out phase itself is saved in test_save13s2.

Both logs end `PROBE FAIL` only because some searches found no scene: 6 key combinations no convoy shows, and my two hand-made fixtures Z21 and Z21b. Their keys are covered by the scenes above, except the trip's own `aside_sig13` (NOT VERIFIED).

## Findings

1. **BLOCKING, B-328. The view's query changes what the sim does when they overlap.** `sim/systems/trips13.gd:2342-2343` (`asking`, `ASKED`), read by the sim at :2332 and :2364.
   - **Cause.** `emerge_block` (:3072) sets the global `asking`. `presentation/view/under_floor_view.gd:668` calls it every frame with no `world_readable()` check, while `match_view._chain_kick` may already have started the next step on a worker thread. The comment at :2342 ("the sim's own looks never read ASKED") holds on one thread only.
   - **Effect.** During the overlap `_way_blocker` does not write or clear `trip.shut13`, which is saved and hashed, and `_hull_way` reads `ASKED` while the view may be changing it.
   - **Second problem, same call.** The view reads the live world mid-step: 36 script errors in the real match, and the rc 139 crash under stress. I did not check whether the match errors already happened at c27f9bf19.
   - **Why the tests miss it.** They ask only between steps.
   - **Steps.** `bash RUN/tmp/revb21/race_game.sh`; `bash RUN/tmp/revb21/r24.sh one r24-one`.
   - **To accept the fix.** No static shared by view and sim, the view asks only when the world is readable, and both runs show 0 hits, 0 differences and 0 script errors. Ruling round26 asks for this.
2. **Minor, for the idle bench. Convoys do more hull tests.** Same six convoys, c27f9bf19 against 112167bd9: average `_box_gap` calls per tick go from 15-21 to 17-644, and the worst single tick from 20764 to 38998. The worst mixes are "the other way, small ones first" and "Leviathan last, two up the lift".
   - `step_blocked` (:1388) now looks at every hull on the floor, up to three times, for each G13-driven vehicle that moves. That is driving vehicles times parked vehicles on one floor, bounded by the floor's bays. It does not run without a G13 order.
   - The peaks come with the way searches (`_clear_way_run`, peak 4 a tick, was 1).
3. **Minor, code read only, not reproduced. The step-aside memo can go stale.** `_layout_new` (:2517) remembers only which vehicles stand where. It leaves out the portal, the floor's walls and doors, and the floor lock. If one of those changes while no vehicle moves, the search is not repeated. `aside_sig13` on a unit (:2958) is also never erased. Both are saved, so this is not a determinism fault. Posted as bug.new.

## Code read
- **Order.** Trips are walked in sorted id order (`_sorted`). Vehicle loops follow the floor's saved array, and ties keep the first in it. No loop that decides who goes first uses dictionary order.
- **Keys.** `stood13`, `block_was13`, `wait13`, `way13`, `net13_way`, `net13_clear` and `park13` sit on the unit's order and go with it; `hull13`, `shut13` and `aside_sig13` sit on the trip. All came back typed equal except the trip's `aside_sig13`, never seen in a save. With G13 off none is written (row 2; the G12 save in row 3b).
- **Floats.** Comparisons use saved values; the save keeps their exact type and value (typed compare).
- **Other statics.** Apart from `asking` and `ASKED`, the sim diff adds no static variable.

## Not reached
- **W, X:** by design, as in the last review.
- **C** (a detour way): its old scene no longer gives a detour. Z16b was saved on a searched way round a hull instead.
- **Old Z16 set-up:** its carrier never leaves the lift exit. Replaced by row 5a, built on the scene of `test_dbg42_a_carrier_chooses_again_while_a_hull_is_still_driving_to_its_bay`.

## NOT VERIFIED
- Anything about the B-328 fix (s2-dbg48) or the other round 26 changes: they are not in 112167bd9.
- Real speed (idle bench later).
- A save holding the trip's own `aside_sig13`.
- A save made by slice 1 with a trip running (row 3b had none; test_save13s2 a6 loads a slice 1 practice save).
- How often a hit changes the hash in normal play: the real match counted hits, it did not compare hashes.

## To repeat
Scripts are in RUN/tmp/revb21; the copies are kept in scratchpad/b21. Refresh `game` and `gamer` to the new commit first.
- `chain.sh <name> <steps>` with steps `r24:targets:r24-targets r24:more:r24-more r24:z16:r24-z16 r24:chain:r24-chain r24:view:r24-view r24:one:r24-one race_game run tests hash old hash5 work`
- then `a5.sh`, `oldsv.sh 74999cb9e` and `old27.sh`
- `race_game.sh` and `work21.sh` patch their own copies by matching source text, so check the counters are in after a refresh.

## Run hygiene
- The first start of the work counter hung on a parse error of my script. Its idle Godot stayed open from 01:38 to 02:13 beside my other runs, so I had two Godots open, not one. I closed it at the end. Closing it let its script start a repeat, which I stopped and cut from the log; the counts above come from the second, complete run (two sections of 12 lines).
