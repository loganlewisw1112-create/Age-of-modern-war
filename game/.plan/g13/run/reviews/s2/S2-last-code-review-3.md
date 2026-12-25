# S2 last code review, part 3 (reva43, commit ce66df370, changes since 33e1fe52e)

**Verdict: REJECT.** One new blocking finding (section 1), besides B-349 (test_trips13 b098, b104, b105: known, with dbg54, not looked at by me). Stopped at 70% of the budget: section 6 lists what is open. **No fix below has been run.**

Logs: `RUN/evidence/s2/reva43/`. Probes: `RUN/tmp/reva43/`.

## 1. Blocking: a plain Move to a spot in a closed cell stands for ever behind an idle vehicle
Only Move orders: no Hold, no Send, no trip.

**Steps (gm-11.log, first order of the match).** The game parks two MB-12 Atlas in bays 1 and 2 of B1. Send the one in bay 2 to (2.76, 1.93). It stops at (11.90, 2.54): "Waiting: a parked MB-12 Atlas blocks its way." It stood 3001 ticks, when the probe stopped. The idle Atlas is never moved, in an otherwise empty hall.
**Second case (gm-one-open.log, 5):** Delver idle at (9.5, 6.5), Atlas sent to (9.40, 7.26), in the front wall of the module room. Same result.

**How often:** 12 of 68 random runs of up to 14 clicks with 2 to 4 vehicles (gm-1: 6 of 30; gm-one-open, two vehicles, one ordered at a time, clicks at x 5.5 or more: 2 of 30; gm-group-open: 4 of 8, stopped early). In all 12 the target of the standing vehicle lies in a cell vehicles cannot enter (map in gm-11.log). The view does send such clicks: it only clamps to the floor's edge, and a right-click on the stairs with a vehicle selected becomes a Move (under_floor_view.gd:2937-2985). A group order also shifts the spots by 0.8 tiles a vehicle, so a click on open floor can put one in a wall.

**Cause, from reading:** `Jam13._drive` (jam13.gd:419-430) searches a way to the raw order target. Farther than 1 tile from the end of the floor's own path it returns "no way"; nearer, the hull search gets a target inside a wall. The service gives up and marks the layout as hopeless (:145, :152), and nothing moves after that. The saved mark is in the logs (`jam {"c": {74: [..., <sig>]}, "s": {}}`).
**New with this commit, from reading, 33e1fe52e not run:** before it, non-carriers under a plain order had no hull check and drove through.
**What the player can do:** a new order to the idle vehicle freed both in the two cases tried (11 and 3). So it is no lock-up, but it breaks s2.jam_rule in ordinary play.
**Smallest fix (not run):** in `_drive`, `to = plain.back()` for every target, as is done for the lift landing. `tmp/reva43/fix.js`, option 1.
**Test to add:** both cases above.

## 2. Follow-up list
1. **A trip stood for ever, 2710 ticks after all Holds were lifted** (test_fz43 case 31, 1 of 50; an31.log, trace31.log). A Delver waits for two idle vehicles that have 26 and 20 reachable free spots. The jam rule sends the Striker to (5.5, -3.5) in the portal's chamber; it is then back at (5.5, 0.5) and is sent again, until the 16 moves are used up. Then the layout is marked hopeless and never looked at again (jam13.gd:196-198). Probably `_send_clear` (trips13.gd:3423) drives it home for an arrival that waits there; not proven. My start layout was artificial (two vehicles in the hall of a full Storage floor). Fix idea: no step-aside spot in a portal chamber, and no hopeless mark after used-up moves (option 2).
2. **Two vehicles side by side at the wall stood for each other** from about tick 1200 to 7000 (ns-9.log; 1 of 40 dense runs of 4 to 8 vehicles). Plain orders to open spots, no Hold. Cause and what frees them: not checked. **Look at this in the same round: it breaks the same rule.**
3. **One that stands aside and is asked a second time loses its order.** `_aside` (jam13.gd:580) wraps the step-aside order in another one and `_give_back` unwraps one level; it then stands with `stay13` until another service ends there. Shown only by calling the functions directly (direct.log); 0 in the 90 random runs that looked for it. Fix: keep the inner order (option 3).
4. **Ordinary group moves are slow.** The spots of a group are 0.8 tiles apart and hulls are longer, so one vehicle waits about 600 ticks and then the first is pushed off its spot (gm-group-open.log 1 to 4: 7 to 11 such waits in 14 clicks).
5. A carrier waiting to load or unload a vehicle with no trip (`net.loads`) is not in `Jam13._fixed` (:435), though the header says a loading carrier is never moved. From reading.
6. `_riding_to` is added to the bays asked of a full floor, where `claims` may already count an order to it. A bay could be refused for a moment. From reading.
7. G13 off: floor tags now step away from each other and the bunker inspector may use smaller text. Only where they overlapped or were cut; "unchanged" is not strictly true.

## 3. What held
- 50 dense random cases (fz2-1.log, fz2-7-50.log): 49 ended. In 19 of them the jam rule served, with 53 steps aside (32 of them in case 31).
- No vehicle on Hold moved, no jump or drive into another, no lost order, no unit lost, no bay kept after the last trip, stock balanced.
- 3 saves during a service: same hash after loading and for 400 ticks against the match that ran on.
- By reading: the state is in `net.jam13`, order keys and trip keys, all saved; loops that decide use sorted ids; no clock, no static state, no path from the view. `Jam13.tick` runs only from `Network13.tick`.

## 4. Changed tests
No weakened check found in the diff.
- Arrival held by an idle carrier, b278, words at the mouth: as ruled in s2.jam_expectations. The old player cases and the Hold case stay, new ones were added.
- b319 swing: `swung == 0` is stricter, and `stood > 0` still proves they met.
- test_floor_view13 `load_all()`: setup, not a cover-up. The match itself loads the list (match_view.gd:219); the test relied on another file having done so. The scaffold blend follows the new sheet.
- **b331 search test: not judged on code.** At my look the worktree file showed no change against ce66df370, so I only read the board fact. As described (call until ASIDE_NEXT is gone, same expected values, plus a check that it ends) it is sound, if the loop has a fixed limit and the "not again" looks still require 0.

## 5. View and HUD (reading only)
Nothing writes sim state. Picking reads the drawn pixels; the overflow alert reads a few trips a frame. "Too big for the lift" agrees with the sim's refusal. No untrue text found, but no text was checked in a running view.

## 6. NOT CHECKED
Copy ce66df370 again first; put `tmp/reva43/test_*43.gd` into `tests/`.
- **The fix:** `node fix.js <copy>/sim/systems/jam13.gd 1`, then `bash tests/run.sh --only=test_gm43::test_gm --from=1 --n=30`, `--only=test_jam13` and all of the suite's trip tests.
- What frees follow-up 2: `--only=test_ns43::test_ns --from=9 --n=1 --free=1`.
- Orders in the middle of a service: only 10 were accepted. I cannot show that a floor damaged or upgraded, or a bunker lost, happened during a service: the probe has them, the logs do not record them for cases that passed.
- Vehicle loading: 3 load orders in all. Borers at work: none. reva42's probe-load.gd.txt (48 cases): not run.
- reva41's own cases for B-341 to B-343: not rerun; test_jam13 has tests for them, which I read but did not run.
- Saves: 3 made, not one in every tenth case as asked for with certainty.
- No existing test file was run by me. View and HUD in a window, G13 off in a run: not checked.
