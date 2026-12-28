VERDICT: ACCEPT

# S2 last determinism, save, replay and cost review (33e1fe52e)

Reviewer: revb22 (Opus 5.6). I built none of it. All runs used `git archive` copies in scratchpad/revb22, one Godot at a time, own save folder. `git diff 85469921d 33e1fe52e -- sim presentation content content13` is empty: the merge brought no code.

No blocking finding. B-328 is fixed: in a real match the hash is the same at every tick with the bunker view open or closed, and with the sim on its own thread or on the main thread.

| # | Check | Result | Log (RUN/evidence/s2/) |
|---|---|---|---|
| 1a | B-328, code read: static variables | PASS. G13 sim files have six. Four are filled once at script load and never written again (`content13.gd:91-93`, `floor_types13.gd:422`). Two are test hooks that stay null in the game (`freight13.gd:22`, `trips13.gd:4660`). `Content._c13` is set on first use, always to the same script. The view's statics hold art, icons and names; no sim file reads them | code |
| 1b | B-328, code read: `asked` | PASS. The view has one call with it: `under_floor_view.gd:711`, `emerge_block(w, trip, _asked)`. `_asked` belongs to that view. Both callers ask only while the world is free. The sim's own looks pass null. With a store given, `_way_blocker` neither reads nor writes `trip.shut13` | code |
| 1c | Real match, view open/closed x sim thread/main thread, 4200 ticks, plan A: raiders in the bunker (1940 floor-ticks), sends, Hold, making way | PASS: the 4 hash files are identical (4200 tick hashes and 9 hashes of the whole state each) | revb22-race-{open,closed}-{auto,off}.log, revb22-race-hashes.log |
| 1d | The same, plan B: the link cut and reopened, 24 sends, 7 shipments, carrier loading (376 ticks), vehicles coming out (199), Hold and Stop | PASS: the 4 files are identical | revb22-race-b-*.log, revb22-race-hashes.log |
| 1e | The view asks while a step runs | PASS: 0 of 110 asks (plan B, threaded, open). The sim looked 442 times, 0 times with a view's store. The coming-out answer was "yes" on 542 frames, so the view really used it. A second open-view run gave 0 of 110 asks, 0 errors and the same hash file | revb22-race-b-open-auto.log, revb22-race-b2-open-auto.log |
| 2 | hash5, G13 off | PASS: `HASH5 PASS (5/5)` | revb22-hash5.log |
| 3a | Same seed twice, and once with every page, card and view question asked each tick | PASS: 4000 ticks SAME at every tick, 31245 asks | revb22-view.log |
| 3b | Replays: test_replay12, test_replay13, and test_practice13s2 (it records and replays PLAY_G13_S2) with the save tests | PASS: `RESULT pass=58 fail=0 files=7` | revb22-tests.log |
| 4 | Save and load at the five moments: in the ring (entering, coming out; IFV and carrier), carrier loading, shipment reserved, Hold mid-job, making way (driving, and waiting after) | PASS: all SAME at every tick, typed equal at save and end. Hold: 4 places on a two-leg job, each saved at the moment, just held, standing and lifted after the load (`16 targets, 0 fail`), plus Hold in the lift | revb22-five.log, revb22-hold2.log |
| 4a | Round 24 scenes again; carrier's bay taken (Z16, Z16b) | PASS for every scene reached | revb22-targets.log, revb22-more.log, revb22-z16.log |
| 4b | 8 convoys saved and loaded every 7 ticks, and asked about every tick | PASS: SAME at every tick, 160 to 261 loads each | revb22-chain.log |
| 5a | G12, slice 1 and 112167bd9 matches saved at t1500/t1560, 800 ticks more | PASS: same end hash as on their own build. No trip was running in these saves | revb22-oldsv.log |
| 5b | 23 saves of 112167bd9 in the middle of trips (6 convoys at 3 moments, a freight job at 5) with the old waiting texts | PASS: `files=23 bad=0`: all load, save again typed equal, and every trip ends within 1453 ticks | revb22-old112.log |
| 6 | Held perf hash b02a6bf9 -> 720e12f5 | CONFIRMED. The new code with only the facing in `_block_sig` (`trips13.gd:4007`) put back to 0.0 gives b02a6bf9 again. It is a saved memo, compared only with itself | revb22-held-explained.log, revb22-held.log |
| 7 | Work counts, practice match with sends | PASS: G13 off calls none of the counted functions. G13 on: the same as 112167bd9 except `_box_gap`, down from 891 to 689 calls a tick (peak 36262 to 28216). The new ring search runs 0.06 times a tick | revb22-work.log |
| 8 | Median tick, 3 alternating runs, busy machine | PASS, no slowdown: see below | revb22-cost.log |
| 9 | Script errors | PASS: 0 in all my logs. The "unit without id" errors did not appear in any open-view run | all revb22 logs |

Median step in ms, lowest to highest of 3 runs (other programs ran, so only the comparison counts):

| Match | G12 979f0fbd | 112167bd9 | 33e1fe52e |
|---|---|---|---|
| G13 off | 1.68 to 2.66 | 1.76 to 2.40 | 1.79 to 1.86 |
| Slice 2 practice with sends | does not exist | 3.82 to 4.25 | 3.14 to 3.66 |

End hashes: G13 off is the same on all three builds (3cfce4d746ee). The practice match is the same on 112167bd9 and 33e1fe52e (b245f4d2ff64).

## Blocking findings
None.

## Follow-up list
1. **Single slow steps while a vehicle waits at the portal** (for the idle bench; not new). In the practice match with sends, 142 of 3000 steps took over 50 ms on the busy machine, the worst about 300 ms. 112167bd9 has the same number in the same places. They come every 5 ticks while a vehicle in the link waits "at the portal", which fits the repeated look in `_tick_trip` (`trips13.gd:2999-3002`, `_settle`); I did not profile it. The sim runs on its own thread, so the picture does not stop for it. Steps: run `revb22-peak22.gd.txt` as a `-s` script in a copy. Log: revb22-peak.log.
2. **The bunker view still reads the live match while a step runs** (code read, not reproduced). `_update_ring` and `_tail_alive` walk `net.trips` without asking `world_readable()`. s2-dbg51 made them read each vehicle once, which removed the errors seen. A trip erased between the loop and `net.trips[id]` could still give a script error. It cannot change the sim: these are reads only. Steps: long open-view run at speed 4 with many short trips; look for script errors from `under_floor_view.gd`.

## Not checked
- Final speed: ORCH measures it on the idle machine. The ten-bunker scene was not run.
- A slice 1 save with a trip under way in my own runs. `test_save13s2::test_a6` loads a slice 1 save and passes.
- The save key `ring_sig13` (a ring in which no vehicle has room to give way): never seen in a save. By reading it is a whole number like the other keys.
- The trip's own `aside_sig13`, as in the last review: never seen in a save (the vehicle's own was).
- 4 of the 12 convoy mixes in row 4b, to save time.
- All runs were without a window. Pictures were not judged.
- Any change after 33e1fe52e, such as work under directive s2.jam_rule.

## Run notes
- No run died of memory; none was repeated for that.
- `five`, `targets` and `more` end `PROBE FAIL` (rc 1) only because some searches found no scene. The three Hold moments and "coming out" missing in `five` were then reached in `hold2`. The other scenes not reached are the ones the last review also missed.
- My first version of plan B stopped sending after the scripted cut of the link, so I ended it, added the reopen order and ran all four again. Only the new runs are counted.
- revb22-race-closed-auto.log has no RC line: I edited the shell script while it ran. Its END line and hash file are complete.
- The game copies are deleted (`RUN/tmp/revb22/mk.sh` makes them again). The search for why plan B stopped sending is in revb22-diag.log.
- Scripts: RUN/tmp/revb22; the measuring scripts are also in evidence/s2/revb22-*.gd.txt.
