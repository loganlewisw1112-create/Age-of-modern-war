# S2 final review (s2-rev5): change c590396c7..1adfac281, B-353 and B-354

**Verdict: ACCEPT. No blocking finding.** Four follow-ups, none of them a crash, a broken save or a wrong result.

Logs and pictures: `RUN/evidence/s2/rev5/`. Probes: `RUN/tmp/s2-rev5/`. I ran the copy `dbg54/game`. Its six changed files match `evidence/s2/dbg56/final-files.md5`; its other sim, presentation and content files differ from the worktree only in line endings. The worktree HEAD is now the merge 47553413c, in which I saw no simulation change.

## 1. Code
- **B-354 is fixed at the cause.** `Jam13._need` (jam13.gd, about line 295) now serves a rider whose order is for another floor. The cabin also takes on riders at a lost or covered landing (`understrike_floor11.gd`, `_tick_transfer`).
- **B-353 is fixed at the cause for the bays.** The way search now knows what is drawn on the full Workshop floor (`HALL_SOLIDS`, floor_types13.gd:438) and tries lanes clear of it first (`_find_way`, trips13.gd, about line 4023).
- No static query state was added, only constants. No new saved field. With G13 off, `floor_way` returns the old `find_path` result; dbg56's hash check is 5 of 5 (read, not rerun).
- The new tests check the faults they are named after. I found no weakened test.

## 2. Follow-ups
**F1 (follow-up, looks only). A vehicle can still drive through a drawn shop or crane leg when a vehicle is parked in the Workshop's drive aisle.**
- Steps: full Workshop; Move a vehicle to a spot in the aisle in front of the bays; Move another from the lift to bay 3 or 4, then back to the lift.
- Result: 10 of 60 tries went 0.34 to 1.40 tiles into a solid, for 10 to 161 ticks. Worst: an Atlas went 1.40 tiles into the parts store with another Atlas parked at (11.1, 6.1). The other 50 stayed clean and none got stuck.
- Evidence: `aisle.log`, tries 2, 7, 19, 24, 26, 31, 48, 51, 52, 55.
- Cause (read): `_find_way` falls back to a way through solids when no clear lane is found, so that nobody is shut in. Its comment says so.
- Why not blocking: nothing sticks, is lost or overlaps another vehicle, and the 60 tries all need a vehicle parked in the aisle. Random play met it too, up to 0.85 tiles deep: 5 of 54 seeds (25, 38 and 59, and 27 and 37 under F2), some on a way along the back wall behind the bays (`solids-25.log`, `solids-33.log`, `switch-off.log`). In the play list pictures I saw none. I did not measure how often c590396c7 did this.

**F2 (follow-up, looks only). A vehicle may stop with its hull inside a crane leg or the wash bay wall.**
- Steps: Move a long vehicle to a free spot between bays, or to a spot on the lift.
- Result: an Atlas stood 0.29 tiles inside a crane leg at (11.07, 2.60) until its next order. Another drove out from 0.70 tiles inside the wash bay wall.
- Evidence: `solids-27.log`, `solids-37.log`.
- Cause (likely, not traced): the place a vehicle ends on is not tested against `HALL_SOLIDS`.

**F3 (follow-up). Single slow ticks.** In 49 of 54 random runs the worst tick was under 300 ms, but it reached 549 ms (seed 16) and 638 ms (seed 54). Other jobs were running on the PC, so the speed test on a quiet PC should decide.

**F4 (follow-up, text). Play list step 1** says the line reads "Fuel 0 / 400". It can show 20, because fuel comes down from the surface first. Step 2 of the list explains this.

## 3. What I ran
| Check | Result | Log |
|---|---|---|
| Review 4's three Moves: small floors, full Workshop, full Storage; 5 pairs, 4 timings | 60 cases, none stuck, longest stand 169 ticks | three.log |
| The same on a small Storage | 20 cases, none stuck | three-small-storage.log |
| The same with real clicks in the window | the lift ran on both times; the held rider was ordered back from the cabin and parked in 142 ticks | win-j5.log, win-j6.log |
| Random play, 38 new seeds, 2 minutes of orders each: Moves, Sends, Holds, Stops, carrier with goods, infantry, lost floors, saves in the middle | none stuck, no overlap, no jump, no vehicle or fuel lost; every loaded save ran the same as the original | play-*.log, solids-33.log |
| 16 more seeds with full floors switched off and on | the same, 0 bad | switch-off.log |
| Saves from older slice 1 and 2 builds | all load; two trips did not end, both explained below | saves.log |
| Play list steps 1 to 5 at 1920x1080 | every step does what it says (F4 aside); no script error | win-o5.log, o5-*.png |
| Traffic, save, load, then load in a new game process | every trip ended | win-t5.log, win-x5.log |

- **Full Storage** has no vehicle bays, so the first Move there is refused and that variant is only partly the scene.
- **The two trips that did not end:** `reva26_qc.sav` holds a broken carrier position from the old bug B-235. `fx13diff.sav` waits because the enemy holds both tunnel ends, and says so.
- **win-j5.log** also has a second round where my click missed the held rider; j6 repeats it correctly.
- **An early version of my random play** sent the switch-off order without its on/off value, so it was refused. The 16 extra seeds cover it.

## 4. Not checked
- The full test suite (the orchestrator is running it) and frame rate or idle speed.
- Starting by double click on the `.bat`, and the real mouse pointer. The window stood off the visible screen and clicks were sent into it.
- Raids on a full Workshop, and the play list in its other direction (Bunker 2's goods kept at Bunker 1).
- Two window vehicles waited up to 450 ticks in the traffic run; I read their reasons but did not trace each one.
