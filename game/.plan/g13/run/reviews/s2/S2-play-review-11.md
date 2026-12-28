# S2 play review 11 (revc23, independent playtest lead) at 6d55fc29e

**Verdict: ACCEPT.** I found no crash, wrong result, broken control or softlock, and no art that is clearly wrong against the approved views. The fixes for B-288, B-290, B-293 and B-294 (sim side) and the Storage and Workshop cards hold in the real game. Two new low bugs: B-297 and B-298. The guard nudged this run at 71%, so it stopped early. Several items are NOT VERIFIED (listed at the end). The most important is the B-292 click and order on a rider in the cabin. A driver fault picked the wrong floor for that test.

**Build.** Scratch copy `C:/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/c22/game` brought to 6d55fc29e:
- The 37 files changed since 85ee7c6af were extracted with `git archive`. cmp against `git show` found 0 differences.
- A full text check found 27 more files that differed only in CRLF. I rewrote them too, and they are now byte-exact.
- `--import` exited 0 with no errors (RUN/tmp/revc23/imp.out).

Runs were in a real window with APPDATA set to RUN/tmp/revc23/appdata. Driver: `RUN/tmp/revc23/d23.gd`, built by `node RUN/tmp/revc23/mk23.mjs RUN/tmp/revc22/d22.gd RUN/tmp/revc23/d23.gd`. Runner: `RUN/tmp/revc23/go23.sh`. Logs: `RUN/tmp/revc23/{g,r,x,d,m,e}.out`. Shots: `RUN/evidence/s2/revc23-shots/`. Montages: `RUN/evidence/s2/revc23-look-{g,g2,r,r2,rc,hud,car}.png`.

## 1. Re-check of this commit's fixes
| Item | Result | Evidence |
|---|---|---|
| B-288 Cancel Trip at the lift | **PASS** | e.out: Cancel Trip at t1321 with the carrier held in the cabin. After the Leviathan's release, the carrier steps off at t1520 (5.6, 3.5) and drives on to bay (12.5, 2.6) by t1595. The IFV is set down at t1641 on the clear landing (5.6, 3.0). 0 TOUCH lines in e.out; GAPMIN n_e3_rel +0.0074 (Leviathan passing, t1549), never below 0. |
| B-289 gate top rail, 4 spots + another bunker | **PASS** (4 spots); other bunker **partial** | revc23-look-g.png (g-02/04/06/08): at all four spots the dark rail runs behind the hull and cutter. No rail pixels lie over the opaque hull; the rail is visible only through the open cab frame. Bunker 2 B3 (look-g2.png, g-09): both gate frames are drawn correctly. The tank sent to (9.5, 0.3) parked at the back wall, not inside a gate, so no hull stood under a rail there. |
| B-290 Workshop Back Rooms (Shift+R) | **PASS** (running state) | look-r.png right, look-r2.png left: the 14 rooms show crew, containers, tanks, cabinets and an engine block on a test stand. No Leviathan and no vehicle is drawn in any room. The hall is unchanged: four-bay row, 32 t crane, lift, stairs. Emergency and shutdown states: NOT VERIFIED. |
| B-292 cabin rider drawn / clickable / card / order / lift label | Drawn **PASS**; label **PASS**; click, card and order **NOT VERIFIED (driver fault)** | m-03 crop: the carrier is drawn in the cabin on B4, and the lift label reads "LIFT · waiting at B4 / vehicles in transit" (true). crop_ids found its rect on B4 (m.out "CROP 3 … ids [74, 48]"). Driver fault: card_of picks the rider's list floor (B2), where it is not drawn: "SEL no rec 74", sel=false. Part k (B4 drag-select, card, S order) was written but not run. New B-298: the lift label is drawn over the rider. |
| B-293 carrier on labelled tiles | **PASS** (B3); B1 not looked at | look-car.png: the carrier on B3 beside the Leviathan and while driving to the portal has no label over it. "BAY 1" and "…module from the command card" sit clear of it. B1 crop m-05 was not opened. |
| B-294 no hp until parked; one state line | Sim **PASS**; card **new B-297** | r.out REP lines: no damaged vehicle gains hp while its order is "move". 76: 180 → 200.25 once idle at (10.4, 3.0). 78: 120 at t2572 (move) → 162.5 at t2672 (parked). 79: 328 throughout its drive, 363 once parked. The card shows one state line, but while driving in it reads "Repairing" (r-02, t2589, hp 120 flat). Repairing-card shot: driver fault (it picked 76, already full: "Ready"). |
| Storage card | **PASS** | x-09 (look-hud.png): 7 lines, no "Vehicle spaces" line, all inside the panel. |
| Workshop card | **PASS** | r-06 (look-rc.png), selection cleared first: "Online / Repairs parked vehicles / Vehicle spaces 4 / 4 · troops 0 / Full Vehicle workshop · running / 4 repair bays · repairs at 150 % / 14 back rooms · Shift+R shows them / Geology: Reinforced". All lines fit. |
| Network rows | **PASS** | d-03, d-04 (look-hud.png): "Fuel B1>B2 x8 / Cancel Order / carrier coming" is now in the same font as its neighbours, with Cancel Order on its own line. "Cancel Trip / Dray Freight / Carrier > 2, to / portal" takes 4 lines and fits. Lift-wait row text (e.out ROWCROP 9): "Cancel Trip / Dray Freight Carrier > 2, to portal / MB-10 Leviathan (lift landing)". Its pixels were shot (e3-lift-row) but not opened. |
| Stock tooltip | **PASS** | x-14 (look-hud.png): "Pick this good. [Hotkey Q] / Salvage 0 / 400 / No keep level: press . to set one. / A carrier loads goods on the portal floor." It sits in its box with no clipping. |
| Park-wait reason on the card | Known open; **not seen** | No vehicle got park_why13 in any run (r.out why '' throughout). |
| "Making way" on the card | **NOT VERIFIED** | m.out MW: IFV with no order on B4's landing, carrier sent to B4. The IFV did not make way for 90 s, and the carrier waited in the cabin with "Waiting: a parked IFV covers the lift landing." The reason is shown. Possibly no way-spot exists on B4 (_way_spot INF, the designed wait). Not root-caused. |

## 2. The owner's list (d.out, r.out, x.out)
| Item | Result | Evidence |
|---|---|---|
| Order | PASS | d.out ORDERS order 83, keep 200 fuel at B2 from B1 |
| Load, travel, unload | PASS | d.out t1292 DELIVERED: fuel B1 210, B2 200. Stock: "Keep level met." |
| Raid hold and turn back | PASS | d.out t380 "blocked by a sabotage at tile 18"; t569 "trip cancelled. The link to Bunker 2 is blocked." |
| Reopen Link | PASS | d.out "Reopen Link / L1-2: Blocked" pressed; t799 "Link Bunker 1 - Bunker 2 is open again." |
| Cancel Trip | PASS | d.out CT2 pressed=true t189, carrier home on B2, no trip. e.out t1321 in the cabin (see B-288). |
| Cancel Order | PASS | d.out CO2 t1393: orders {}, delivered shipment kept |
| Full Storage floor | PASS | x.out t1938 full13 storage; card as above; back rooms shot x-11 (not opened) |
| Full Workshop, four repairs sent before the first arrives | PASS | r.out: all four trips by t2067 ("R ALL SENT"). The first arrival on the workshop floor was at t2272. 78 needed one retry ("[x]Send" disabled at t1844 while others were moving). All four were repaired by t4172. |

## 3. Still unverified from earlier reviews
| Case | Result | Evidence |
|---|---|---|
| 3b refit with three vehicles incl. a two-bay one | NOT VERIFIED | Part f was rewritten to empty B1 first and park the Leviathan there by script. f was running when the guard nudged; f.out not read. |
| TOUCH classification | Partial | e.out 0, m.out 0. c.out not run before the stop. |
| "Friendly fire!" alerts | **Scenario, not driver, not S2** | It appears at the same tick (t414/415) in g, x, r and m, after "Our units are under attack!" at t334, whatever the driver does (part g only parks the Leviathan). Source: hud.gd:2284, the G7 STRAY8B FriendlyFire event (a stray round from the practice scenario's surface fight hits our own unit). Not a G13 bug. |

## Driver faults (not game bugs)
- card_of selects on the rider's list floor, not the floor where the cabin is drawn (B-292 m1, e3 cancelled-in-cabin): sel=false, and the card read was another unit's.
- The r-card-repairing shot picked dmg[0] (already full).
- The Bunker 2 gate check: the target spot is not a gate on that floor's layout.

## Trivial cosmetics (not counted)
- In the HUD font, a capital D reads like O: "Oray Freight", "Oig Plans" (look-hud.png, look-g2.png).
- The B3 floor labels "MODULE SLOT" and "BAY 1" touch each other (look-g.png).
- While the carrier creeps past the Leviathan (e.out t1520-1551), its wait13 toggles between "Waiting: an MB-10 Leviathan is passing." and "" every tick. The card line may flicker.

## Bugs logged
B-297 (low, HUD words), B-298 (low, art) in BUGS.md.

## NOT VERIFIED (commands)
- B-292 click, card and S order on the cabin rider: `node RUN/tmp/revc23/mk23.mjs RUN/tmp/revc22/d22.gd RUN/tmp/revc23/d23.gd && bash RUN/tmp/revc23/go23.sh k` (part k is in add23.gd), then open `revc23-k-*` and read "K CABIN SEL" / "K AFTER S".
- 3b refit with the two-bay vehicle: `bash RUN/tmp/revc23/go23.sh f`, then grep "F STAGED\|F B1\|F PAIR\|F FULL" f.out.
- TOUCH classification for part c: `bash RUN/tmp/revc23/go23.sh c; grep TOUCH RUN/tmp/revc23/c.out`.
- Making way on a card: needs a floor with a free way-spot (e.g. B2 bays). Change part m's MW step to use B2's landing, then `go23.sh m`.
- Back rooms in the emergency and shutdown states: needs a raid on, or a switch-off of, B1 in part r (Switch Off Sh+O), then Shift+R.
- Lift-wait row pixels: open `RUN/evidence/s2/revc23-shots/*e3-lift-row*`.
- B-293 on B1: open `revc23-m-05-crop-m1-landed-B1.png`.
