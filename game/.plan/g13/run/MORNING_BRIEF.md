# Morning brief, 2026-12-21 (ORCH, written 07:25, updated 08:10)

Slice 2 = freight between two bunkers, plus the Storage and Vehicle workshop full floors.

## Where it stands
Slice 2 is not merged yet. It is in its last fix round: one debugger is fixing four parking bugs found by the overnight reviews. After that come one more code review, the full test suite, the speed bench, and the PR. Nothing was pushed overnight. Slices 3 to 9 have not started.

## Done overnight (4 commits on branch g13-s2, local only)
- 6d55fc29e: lift landing, parking, workshop repairs, views and cards (B-284 to B-296).
- d2ef0e32f: a vehicle waiting for a parking spot says why on its card.
- 12e335235: your orders always win over parking (B-297 to B-301).
- e905e3a4d: lift labels keep clear of a vehicle in the cabin (B-302).

What that fixed, in game terms:
- A carrier can no longer creep deeper into another vehicle while backing out of an overlap.
- The lift never sets a vehicle down on a covered spot; a carrier that steps off clears the landing.
- A full Workshop repairs only a vehicle parked in its repair bay, and its card says "Repairing" only then.
- A vehicle riding the lift cabin is drawn, clickable, shows its reason, and right-click gives it a move order (it used to send an infantry deploy).
- The gate rail no longer draws across the Leviathan. Workshop Back Rooms show only vehicles really there.
- Cards: one state line; Storage card no longer shows "Vehicle spaces 0 / 0"; Stock page wording is plain.
- After you move or stop a vehicle, the game no longer drives it off to a parking spot later.

## Checks (on 12e335235 unless noted)
| Check | Result |
|---|---|
| 15 slice-2 test files | 345 pass, 0 fail |
| G13 off: five-seed hash matches G12 | PASS |
| Old saves from four earlier commits load, run, re-save the same | PASS (16 of 16) |
| Same seed twice gives the same end state; 38 save-and-load cases | PASS |
| Carrier route overlap | 0 ticks |
| Deliberately broken variants caught by the tests | 25 of 25 |
| Play review (your whole slice 2 list, on 6d55fc29e) | ACCEPT |
| Determinism review | ACCEPT |
| Code review | REJECT (see below) |

## Still open (being fixed now)
- B-303 (major): "load onto carrier" and "service" orders did not stop the game from later driving that vehicle to a parking spot.
- B-304, B-306: three kinds of automatic parking order were not re-checked, so two vehicles could be sent to one spot, and a parker could creep toward a vehicle standing on its bay.
- B-305: card says "Repairing" on a switched-off Workshop.
- Small: the lift-cabin card hint says right-click sends the vehicle to the surface; it sends a move.

The code review has rejected three rounds in a row, each time on a sibling of the bug just fixed (all in automatic parking). The current debugger was told to list every sibling path first and fix them in one shared place.

## For you (nothing blocks on these)
- OWNER_REVIEW.md: Workshop Back Rooms re-export (B-290) and vehicle scale on the floors (B-291, true metre scale, logged as not a bug).
- One question, also in OWNER_REVIEW.md: a vehicle with no order standing on a lift landing or in a portal lane may be driven a few tiles aside so traffic can pass (it says why; a vehicle on Hold is never moved). A vehicle you moved there earlier and that has gone idle counts as "no order". Keep that, or should anything you placed stay put until you move it? I kept it as built.

## Not verified
- Full test suite and idle speed bench on the final slice 2 commit (done at ship time).
- Real-game shots: "no free bay" line on a card; "Making way" on a card; Back Rooms in emergency and shutdown states; refit with a two-bay vehicle.
- Speed timings overnight were taken with other agents running, so only the hashes count.

## Team stats overnight
11 subagent runs audited since about 3 am (Opus 5.5 and Sonnet 5.5 only); every audit inside its budget, 0 over-cap. One debugger still running.

## Update 08:10
The parking fixes for B-303 to B-306 are written but not committed: with them in, 2 of the 356 slice-2 tests fail (two older carrier tests) and 1 of 40 broken variants is not caught. The first debugger reached its budget; a fresh one is finding the cause now. G13-off hash still matches G12.

## Update 09:15
The parking fixes are now committed as c27f9bf19 (B-303 to B-307): 361 slice-2 tests pass, G13-off hash matches G12, route overlap 0, 45 of 47 broken variants caught (two missing tests being written). One more real bug was found and fixed on the way: a queued vehicle parked just short of its repair bay and was never repaired. Three fresh reviews (code, determinism, play and look) of that commit are running.

## Update 09:20
Code review of c27f9bf19: REJECT again, but narrower. It judged the two new shared gates complete, and found (1) B-308: with G13 off, a vehicle starts repairing one tick early on the tick a Workshop finishes building, which breaks the "G13 off = G12" rule (found by reading; the hash check did not catch it), and (2) B-309: one more automatic move (making way at a lift landing) that was not behind the parking gate. A debugger is proving and fixing both. Determinism and play reviews still running.

## Update 10:00
- Determinism review of c27f9bf19: all save, replay and hash checks pass; it measured B-308 (G13 off: heal one tick early when a Workshop finishes building). Fix in progress.
- Play review of c27f9bf19 hit its budget before writing up, but logged two bugs from real play: B-310 (on the Leviathan's floor, a vehicle on a trip drove through the parked Leviathan, and a carrier stepped off the lift into it) and B-311 (a single vehicle stops 1.2 tiles left of where you right-click). Both go to a debugger next.

## Update 10:35
- Committed 2ed5feba2: G13-off repair timing matches G12 again (B-308, proven then fixed), and making way / driving on now go through the parking gate (B-309). Checks on it: 369 tests pass (16 files), G13-off hash matches, route overlap 0, 50 of 52 broken variants caught.
- Still open: the overlap class. Five rounds in a row have each fixed named cases and the next review found another way a vehicle the game itself drives can end up inside another hull (latest: B-310 from real play). A fresh debugger is now fixing the class at one shared place (a per-step guard for every vehicle the game drives, as carriers already have) instead of one more case. Also B-311 (right-click lands 1.2 tiles off for a single vehicle).
- ORCH error, corrected: one budget-audit line was posted with placeholder numbers before the real usage arrived; it is marked void on the board and the real audit is recorded (inside budget).

## Update 16:12 (2026-12-21, for your return)
- Resumed after your pause. Opus 5.6 helpers allowed by you.
- In progress: the overlap and right-of-way round (s2-dbg46). Not committed until every check passes. Last good commit: 2ed5feba2.

## Update 17:09
- COMMITTED 66a0f4eb4 (local, not pushed): the overlap and right-of-way fixes, bugs B-310 to B-318. 401 tests pass (17 files), G13-off hashes unchanged, 88 of 88 broken variants caught.
- Found while reading the real-match replay: B-319, the freight carrier can set off into a Leviathan that is still passing (9 ticks, 0.6 tiles). Being fixed.
- Two older tests broken by slice 2: Cancel Trip button too tall (B-320), draw order at the tunnel mouth (B-321). Being fixed.
- The rest of the full suite is running early to catch more like these. A first try ran the PC out of memory and proves nothing; it was restarted in small parts.

## Update 00:35 (Dec 22)
- The PC ran low on battery and slept at 5:14 PM (Windows logs the reason as "Battery"), and woke at 12:27 AM, so about 7 hours passed with no work done. Nothing was lost; both helpers and the test suite carried on when it woke.
- State is otherwise as in the 17:1x update: 66a0f4eb4 is the last commit; B-319, B-320 and B-321 are being fixed; the rest of the full suite is running.
- 00:33: committed 112167bd9: Cancel Trip button back to normal size (B-320), draw order at the tunnel mouth right again (B-321). 216 tests pass, 5 of 5 broken variants caught.
- New: B-322, coloured wall pipes are drawn across a Leviathan driving through the tunnel mouth. Being fixed.

## Update 01:04
- Freight carrier overlap (B-319): settled. It is normal G12 movement (your Leviathan's turn swings its tail into the waiting carrier); slice 2's code adds nothing to it. A test now guards that.
- Two of the three slice 2 reviews are running: code and plan, and saves/determinism. The play review follows once the tunnel mouth drawing fix lands.
- Full suite: first 2 of 30 parts passed (191 tests, 0 failures); the rest is running.
- Sonnet helpers now run on Sonnet 5.6, which you have not approved, so all helpers run on Opus 5.6 until you answer.

## Update 01:25
- The final code review has already found real problems in the tunnel traffic rules: on a floor with two tunnel mouths, two departing vehicles can wait for each other for ever; and a floor upgrade never finishes while a vehicle there is on Hold. Slice 2 needs one more fix round before it can ship.
- The saves review is testing whether the bunker view can disturb the simulation when both run at the same moment. Not proven yet.
- Tunnel mouth drawing fix: looks right in game, but 22 of 8788 layering cases in an older test are wrong; being fixed.
- Two older tests were out of date (workshop art, four-vehicle repair) and are corrected; neither was a game bug.

## Update 01:40
- Final code review: NOT accepted. Final saves review: still running, also not going to accept. Fix round 25 has started on five faults:
  1. The bunker view can disturb the simulation when both run at once (confirmed in a real match). Most serious: it can make replays and saves disagree.
  2. Two departing vehicles on a floor with two tunnel mouths can wait for each other for ever.
  3. A floor upgrade with a vehicle on Hold waits for ever and does not say why.
  4. A newly built vehicle's first step can swing slightly into its neighbour.
  5. In a raid, a waiting vehicle can turn into another one while defending itself.
- After that: the reviews run again, then the play review, then the merge.

## Update 02:05
- Committed 65f7aa360: the pipes, sign, lamps and rail at the tunnel mouth no longer show on top of a Leviathan (B-322, B-323). 167 tests pass, 15 of 15 broken variants caught.
- The full suite found two more slice 2 faults: a trip that never ends when the far bunker is destroyed (B-329, fix passing in a test copy) and the freight carrier never looking damaged although its damage art exists (B-330, being fixed).

## Update 02:19
- Saves review finished. One blocking fault (the bunker view disturbing the simulation). Everything else it ran passed: old saves, save and load in every new traffic scene, replays, G12 match on all five seeds.
- A fresh helper is finishing the fix round; a second one is adding the carrier's damage pictures.
- Your C: drive had dropped to 0.5 GB free. I deleted finished test copies of my own; it is back to about 24 GB.

## Update 03:52
- Full suite (code from a few commits back): 2783 passed, 7 failed in 344 files. Five of the seven are fixed or were test problems; two are being fixed.
- All eight vehicle fixes are now written. In a real match with the bunker view open or closed the simulation is identical at all 4000 steps checked, so the view no longer disturbs it. The full proof run is under way.
- Three more faults found: a damaged carrier looks whole on the surface (B-333), a vehicle riding a carrier vanishes at the tunnel ring (B-334, seen in a shot), a freight job may take a carrier that is on Hold (B-335, being checked).
- The PC slept from 02:43 to 03:41 because the battery ran down.

## Update 04:20
- Owner approved Sonnet 5.6 for helpers.
- First whole run of the 45 slice test files on the new vehicle fixes: 798 passed, 3 failed. The helper reports two of the three fixed; the third is being looked at. All 45 will run again on the final code.
- Carrier damage pictures: the last helper finished nothing usable. My rule for how far the ramp may move between pictures contradicted your approved bent ramp; I corrected the rule and a fresh helper is building it.
- Slice 2 merges into the main branch without conflicts (checked, not merged).

## Update 05:23
- Owner approved three speed changes: one last slice 2 review (only faults met in normal play block), slice 3 beside slice 2, helper budgets up to 900k.
- Slice 3 started: power grid and residents; water, medicine and underground farm sheets.
- Slice 2 vehicle fixes: all written. The longest traffic test file passes, 88 of 88. The rest of the proof chain runs by itself.

## Update 06:02
- Slice 3: each bunker's own power grid and its residents are built, tested and committed on the slice 3 branch (off by default). Next builder is on water, air, food, medicine and housing.
- Slice 3 drawings: water plant, medicine floor and underground farm drafted; being improved before the art director judges them.
- Slice 2: carrier damage being finished and installed; vehicle checks 433 of 433 so far, last group and the sabotage checks running.

## Update 07:47
- Slice 2: all vehicle and carrier fixes are saved on the branch (85469921d) and combined with the latest main game (33e1fe52e). Three independent reviewers and the full test suite are running on exactly that version. Then speed test and merge.
- Slice 3: life support floors, five supplies, housing and morale are built and saved. Next: moving water and medicine between bunkers, governance, evacuation and shortage alerts. Medicine floor art rebuilt and much better; second art review next.

## Update 08:34
- Slice 2 play review: ACCEPT. The whole play list works, no crashes, no errors. Visible faults found (Workshop crane past the floor edge, missing fuel message, texts) are being fixed.
- Slice 2 code review: not yet. One more way two vehicles can block each other for ever was found (Hold and then Stop on a carrier in the tunnel lane). Instead of repairing cases one by one, a general rule is being built: no vehicle may stand stuck without the game clearing the jam.
- The full test run was stopped at 7 of 31 parts because the version changes; it starts again on the new one.

## Update 09:40
- Slice 3 floor art: water plant and medicine floor passed the art director (waiting for your approval). The farm is at the same level, one worker animation left. All three are now being brought into the game.
- Slice 2: Workshop and Storage floor edges fixed on screen; the fixes are being tested. The general rule against traffic jams is being tested on many random runs.

## Update 14:13
- Slice 2: the last code review rejected it. Two blocking traffic faults (a vehicle can wait for ever behind a parked one; some waiting messages are wrong). One helper fixes both, then the checks run again. The rest of the review was clean.
- Slice 3: the civilian bunker screens are done. Water plant, medicine lab and hydroponics are in the game and look right in the window. Homes, clinic, life support and commons are being designed now.
