# Slice 2: last play check, second review (revc26)

Commit ce66df370, branch g13-s2, 2026-12-22. Played from the worktree with the command line of PLAY_G13_S2.bat, own save folder.
Pictures: `RUN/evidence/s2/revc26/`. Logs: `RUN/tmp/revc26/*.out`. Six pictures: `RUN/evidence/s2/owner-shots-2/`. The owner's own playtest is OWNER PENDING.

**Verdict so far: ACCEPT for what was played, NOT YET a verdict for the merge.** No blocking fault found.
**A blocking fault could still hide in what is open:** the full Workshop floor (owner's step 4, second half) and the repair of four vehicles in it
(step 5) were not played on this commit, and most of the changes since the last review (B-337, B-346 to B-348) are on that floor.
Stopped at 70 % of the call limit. One run closes the largest gap: `o6` in `RUN/handoff/revc26.json`.

## Owner's list
| Step | Result | Pictures |
|---|---|---|
| Start | PASS with the .bat's command line; the .bat itself was not double-clicked | o1-01 |
| 1 Keep 200 fuel at Bunker 2 | PASS. Page read "Fuel 20 / 400 · keep 200 · from Bunker 1 · Next: waiting for a carrier." (text: 0 / 400; 20 had already come from the surface) | o1-02 to 05 |
| 2 Carrier drives, kneels, loads, enters | PASS, 180 loaded, as the text allows. "coming / loading / moving" in Network not seen: I opened the page after the cut | o1-06 to 16 |
| 3 Raid, held, turned back, Reopen Link, delivered | PASS. Total fuel 420 throughout, top bar 1400, cut at tile 18 of 30, reopened, 200 delivered, all scouts gone | o1-16 to 45 |
| 4a Full Storage | PASS: dig, fit-out, full; card says 1600 of each and 4 back rooms; hall matches the approved sheet, one set of walls | g7-01 to 25 |
| 4b Storage back rooms (SHIFT+R) | NOT CHECKED | |
| 4c Full Workshop and its back rooms | NOT CHECKED | |
| 5 Four damaged vehicles repaired together | NOT CHECKED | |

After step 3 the carrier parked on Bunker 1's **Workshop floor (B1)**, not on B2 where it started (o1-45). The last review's run ended the same way.
Step 5 of the text says it parks on its own floor. Both reviews played steps 4 and 5 in a fresh match, so nobody has seen whether it is in
the way when the list is played in one sitting. `o6` does exactly that.

## Open from last time
| Check | Result |
|---|---|
| A parked vehicle makes way and says why | PASS. IFV on the lift landing: "Making way: the APC needs the lift landing."; on Hold it stays, the other says "Waiting: a parked IFV covers the lift landing.", Network names the IFV; after Stop it moves (w7-01 to 21) |
| Load and unload a vehicle on the carrier (Shift+L) | PASS for the function: loaded, carried to Bunker 2, unloaded (v6). See follow-up 1 |
| Ore keep order | PASS: keep 100, 300 / 100 after delivery (g6). Scripted raid switched off by my driver |

## What changed since
| Check | Result |
|---|---|
| Full Storage in place | PASS, see 4a |
| Full Workshop, scaffold at bay 4, pit and slabs under vehicles | NOT CHECKED |
| A plain click on each parked vehicle | PASS on the seven floors at the start, 1920x1080: 7 vehicles and 4 soldiers, middle, top and lower end each (z6). Workshop bays NOT CHECKED |
| A click on a loaded carrier and on a vehicle in the tunnel mouth | NOT CHECKED: my first try did not move the real pointer, which the view reads. Driver fault, fixed, not rerun |
| Stock message while fitted out | PASS: "Fuel 200 / 0 · Goods coming in now go to the surface stock: its Storage is being fitted out." (g6-12) |
| Stock message when full, or a full Storage switched off | NOT CHECKED. At 400 / 400 with a keep of 200 it says "Keep level met."; no load was on its way |
| Hold in Stock and Network | PASS: "The carrier is on Hold: take it off Hold."; Network "on Hold" (g7-11, g6-03) |
| Labels | No overlap in the pictures I opened, at three window sizes. The bunker screen has no zoom; the surface showed no labels at six zoom steps |

## Traffic
- `t6`: 12 vehicles, 12,000 ticks, nearly all bays taken, so many sends were refused with a reason. `t8`: 9 vehicles, 12,000 ticks, 56 trips, Holds in between.
- All `t6` trips ended after 553 more ticks. No jump: the fastest step was 0.28 tile a tick.
- The overlap finder reported one pair (t8, tick 2887). Checked: one IFV was in the lift cabin on another floor, only one is drawn (t8-18). Not a fault.
- Making way looked natural in the five cases I have pictures of: one short drive, no turning on the spot, no driving to and fro.
- The long waits I traced (about 580 to 730 ticks) were behind a vehicle my driver had put on Hold.
- Limits: my driver looked every few game seconds at best, in `t8` often only every 300 ticks. A short twitch could be missed.

## Save and load
- Saved with trips running and loaded in the same session (`t8`, 3 trips): the same trips went on. PASS.
- Quit, new process, load, play on (`u6`): PASS, but no trip was running in that save.
- Quit and load **in the middle of traffic**: NOT CHECKED. The save is there, the run (`x8`) was stopped.
- In `x6` the Machine destroyed Bunker 1, undefended for 13 minutes. The game went on; the vehicle in the link arrived at Bunker 2.

Script errors from the game: 0. `x6.out` holds 1,531, all from my driver, which expected two bunkers. No memory crash, no rerun for memory.

## Blocking findings
None so far.

## Follow-up list
1. **Loading a vehicle on the carrier shows nothing for 40 seconds.** Shift+L: the carrier's card says "Ready", nothing moves, then the vehicle is on the deck. Unloading waits the same way. Only the grey buttons hint at it. The 800 ticks are planned (`vehicle_ticks`), the silence is not. Borderline for "normal play"; I do not call it blocking because the order works and is not on the owner's list. (y6-01 to 11)
2. A vehicle queued for the lift gives no reason: up to 450 ticks in `t8`, about 100 in other runs.
3. The rising lift platform is drawn over the hall floor in front of the shaft (t6-43). Same drawing code as G12.
4. For under half a second after SHIFT+F the floor is bare, without walls (g7-02).
5. Loss of a bunker: the alert reads ": 200 ammo lost (destroyed).", no bunker name. The top bar also fell by 400 fuel and 400 ore, which I saw in no alert.
6. A small Storage that reads "Disabled" still takes goods and says nothing (g7-12, 13). Intended by B-232, but odd to a player.
7. Floor labels hop up and down as vehicles pass (w7-03, 04).
8. "View NE [Q/E]" stands on the bunker screen, where the view cannot turn. Old.

## Not checked
- 4b, 4c and 5 above; Workshop clicks; loaded carrier and tunnel mouth clicks; full and switched-off messages; quit and load in mid-traffic.
- The owner's list at 1600x900 (steps 1 to 3 ran at 1280x720). The .bat by double click. Frame rates.

## About my run
- Changed by my driver: extra vehicles added for traffic, the scripted raid switched off in `g6`, `g7` and `t8`, fuel put into Bunker 2 directly in `g6` and `g7`. Orders to another floor were given by command, not by mouse.
- I broke a rule three times: `python -` with empty input. It did nothing; reported on the board.
- From `z6` on my driver moved the real mouse pointer of this PC.

---

# revc27: the rest of the review, and the verdict for the whole of it

Commit ce66df370, 2026-12-22, played from the worktree with the .bat's command line and own save folders. Pictures: `RUN/evidence/s2/revc27/`. Logs: `RUN/tmp/revc27/*.out`.

## Verdict: REJECT

One blocking fault, in what the player sees, on the full Workshop floor. Everything else on the list works. No crash, no broken save, no wrong count.

## Blocking finding
**Every vehicle that arrives at or leaves the full Workshop drives sideways through the wash bay:** through both of its side walls and through the borer being washed in it. That painted borer covers the vehicle while it passes.
- Steps: owner's step 4 (full Workshop), then step 5. Keep Bunker 1 / B1 open and watch a vehicle come off the lift. Or send a parked vehicle away.
- Seen with an IFV sent by U from Bunker 2 (w9-03: only its green ring and route line show, the hull is hidden) and an MB-05 Badger, leaving (f7-19) and arriving (f7-26: hull cut by the wall). It takes about a second at normal speed.
- Cause as far as I read it: the lift landing is at (5.6, 3.0), the bays start at (10.4, 3.0), the wash bay fills 6.0 to 8.25 by 1.0 to 5.0. `HALL_BLOCKS` in `sim/systems/floor_types13.gd` leaves it open on purpose, so the straight way goes across it. The approved layout goes lift, drive aisle, wash bay lengthwise, aisle, repair bay (`docs/g13/workshop/workshop_wireframe_v1.png`).
- Why blocking: the rule is "a fault a player meets in normal play", and step 5 shows it four times. It costs the player nothing but the look. I do not know since when it exists; no earlier row in BUGS.md names it.

## Owner's list, one sitting, 1600x900 (`o6`)
| Step | Result | Pictures |
|---|---|---|
| 1 Keep 200 fuel | PASS ("Fuel 20 / 400", 20 had come from the surface) | o6-05 |
| 2 Carrier drives, kneels, loads 180, enters | PASS | o6-06 to 09 |
| 3 Raid, held, turned back, Reopen Link, delivered | PASS. Fuel total 420 throughout, raiders gone | o6-16 to 45 |
| 4a Full Storage, 4 back rooms | PASS | o6-49, 50 |
| 4b Full Workshop, 7 back rooms | PASS | o6-54, 55 |
| 5 Four vehicles sent and repaired | PASS for the function, FAIL for the drive through the wash bay | o6-72 to 74, w9-03 |

**The carrier.** After the turned-back trip it parked on its own B2. After the delivery it parked on B1, the Workshop, beside the IFV. Before the fit-out it moved to B2 together with the IFV. In step 5 it stood on B2 and took no repair bay. All four damaged vehicles stood in the four bays at tick 8049, and all were at full health at tick 9143.

**Is the text true?** Two sentences are not quite:
- "The Dray carrier parks on its own floor": not after step 3, only again after step 4 has moved it.
- "are repaired together": they hold a bay at once, but they arrive one by one. When the tank arrived, the IFV and the recon car were already repaired and the APC was 1 point short.

## Workshop floor
| Check | Result |
|---|---|
| One set of walls, no hole under crane or scaffold | PASS, against the approved stage sheet and layout (o6-55, o6-72). The approved views of the finished hall are not in docs/g13; I compared with those two |
| Scaffold at bay 4 | PASS: gone with a vehicle in the bay, back when it leaves, gone again when one comes in (f7-14 to 38) |
| Pit and slabs under the vehicles | PASS: IFV and MB-06 Striker stand on the pit (o6-72, f7-13) |
| Clicks in the bays | PASS: IFV, APC, recon car, tank; then Striker, tank, carrier, Badger in bays 1 to 4. Middle, top and low end each gave the right vehicle |
| Wash bay | FAIL, see above |

## The other open checks
| Check | Result |
|---|---|
| Click on a loaded carrier | PASS (y7-11) |
| Click on a carrier in the tunnel mouth | PASS for middle and top. One low click hit nothing: the carrier had driven on between my clicks (y7-12, 13) |
| Storage switched off | PASS: "Fuel 220 / 0 · Goods coming in now go to the surface stock: its Storage is switched off." (o6-101) |
| Storage full | PASS: "... its Storage is full.", then the alert "Bunker 2: 100 fuel went up to the surface stock, its Storage is full." (o6-102, 103) |
| Quit, new process, load in the middle of traffic, play on | PASS: 9 vehicles, 2 trips running (one vehicle in the lift stage, one in the link); both arrived, new trips ran, all ended (x8) |
| Dense traffic run | PASS: 2,400 ticks at normal speed, 7 vehicles, position and turn compared every drawn frame: no jump, no overlap, no driving to and fro, no turning on the spot. All trips ended (d9) |

Script errors: 0 in every log. All runs ended rc 0, no memory crash.

## Follow-up list (in addition to revc26's)
1. **The carrier stands about 30 seconds behind a parked Leviathan that does not block it.** After step 4 the carrier is in bay 2 of B2. Ask for another shipment: on B3 it stands 608 ticks at (6.4, 3.0) with "Waiting: a parked MB-10 Leviathan blocks the way to the portal.", then drives round the Leviathan, which has not moved. Measured in f7 (ticks 2332 to 2940); the same message and a similar delay in o6. From bay 1 of B2 it does not wait. Close to normal play. Not blocking for me: it is not on the owner's list, it names a reason and ends by itself.
2. The two sentences of the play list above.
3. A vehicle waiting its turn for the lift says nothing, up to 574 ticks in d9 (revc26's follow-up 2, longer here).
4. The Workshop floor is also bare, without walls, for a moment when the fit-out begins (o6-53; revc26's follow-up 4).

## Not checked
- The .bat by double click. Frame rates. Emergency and switched-off looks of the full Workshop. The Leviathan in bays 3 and 4 (it cannot use the lift).
- Whether the wash bay fault is older than this commit.

## About my run
- The real mouse pointer was not moved. My driver replaced, in memory only, the 8 places where the bunker view and the floor list read the pointer; clicks went in as input events. So the click results do not cover how the game reads the real pointer; revc26's z6 does.
- The windows stood outside the screen area.
- Changed by the driver: the scripted raid switched off after step 5 and in f7, w9, d9; Striker, tank and Badger added in f7; Bunker 2 filled with fuel for the full message; moves to another floor given by command.
- Driver faults: an order to park on the full Storage, which has no bays (rightly refused); the Stock page left open during the f7 clicks.
- Two of my commands were denied. Each ended with a stray `python -`, which the rules forbid. Nothing in them ran. The first also held the board post of the blocking finding; I did not send that post again, so the finding is here and in my report.
