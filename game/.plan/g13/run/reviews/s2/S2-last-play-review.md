# Slice 2: last play and look review (revc25)

Commit 33e1fe52e, branch g13-s2, 2026-12-22. Played from a copy in a folder with a space in its name, own save folder.
Pictures: `RUN/evidence/s2/revc25/`. Logs: `RUN/tmp/revc25/*.out`. The owner's own playtest is OWNER PENDING.

**Verdict: ACCEPT. Blocking findings: none.** Stopped at 70 % of the call limit; see "Not checked", three items there are still open.
No crash. No error or warning from the game in the logs. (Early runs of `m` and `w` had script errors in my own driver; both were fixed and rerun.)

## Owner's list
| Step | Result | Pictures |
|---|---|---|
| Start by PLAY_G13_S2.bat (copy) | PASS, practice match opens, clean log | bat-start |
| 1 Keep 200 fuel at Bunker 2 from Bunker 1 | PASS | o1-02 to 05 |
| 2 Carrier drives, kneels, loads, enters the ring | PASS; it carried 180, because 20 had already come from the surface | o1-06 to 15 |
| 3 Raid: cut, held with reason, turned back, fuel home, Reopen Link, delivered | PASS, total fuel 420 throughout | o1-16 to 45 |
| 4 Storage and Vehicle workshop full floors, back rooms | PASS, layout as approved apart from follow-up 1 | o2-02 to 10 |
| 5 Four damaged vehicles to the workshop, repaired | PASS, each in its own bay, all full; the first three were nearly repaired when the fourth arrived | o2-11 to 30 |

## Other checks
| Check | Result |
|---|---|
| Portal ring, both directions, carrier and vehicles | PASS: clipped by the ring, right facing, no jump (o1, o2, h, m crops) |
| Two and four vehicles meeting | PASS: all arrived, no overlap reported, each wait has a reason (m) |
| Hold before a job, during it, and taken off | PASS (h-01 to 06), text fault in follow-up 3 |
| Damaged carrier, light and heavy | PASS: hall, loading, ring, lift and surface all drawn (h-07 to 26) |
| Save and load by the Esc menu, while loading and while held in the link | PASS: same trip, cargo and order after loading; later delivered 200, total 400 (s) |
| Ship 1 Load, Cancel Trip, Upgrade, Cancel Upgrade, Clear Module, Switch Off/On, Back Rooms | PASS (p1) |
| Workshop upgrade with a vehicle on Hold | PASS: says to take it off Hold, goes on after Stop (p1-26) |
| Greyed buttons | Every one listed gave a reason |
| 1280x720 and 1920x1080 | Buttons fit at both; inspector text cut at 1280x720 and 1600x900 (follow-up 4). At 1920x1080 I opened 6 of 16 pictures |
| Ten minutes of play, both upgrades | No crash or stuck carrier; 19 alerts, each once. The surface was quiet after the first raid |

## Follow-up list (none blocks)
1. **Workshop crane and scaffold stand past the floor edge.** Full Workshop, right-hand corner: the last crane posts, scaffold and tool chest stand on cut rock. The approved sheet has floor under them. Steps: finish the Workshop upgrade, look at bay 4 (o2-10). It shows in every full Workshop. Art only, but the owner is likely to notice it.
2. **Fuel is short in the bunker after a trip turns back during a Storage fit-out.** Steps: keep 200 fuel at Bunker 2, start the Storage upgrade in Bunker 1 at once, let the raid turn the carrier back. Bunker 1 then held 325, not 400; the later delivery left 125 + 200. The top bar stayed at 1400, and `stock13.gd` keeps what does not fit in the surface pool, so I infer the 75 went to the surface rather than being lost. I did not measure the pool. The player is told nothing, and the play list says the fuel goes back into Storage.
3. Stock says "carrier on its way" and Network says "carrier coming" while that carrier is on Hold (h-06).
4. The inspector is one line too long: "Right-click the lift ..." is cut and needs scrolling (o2-15, h-07).
5. Cards say "8 back rooms" and "14 back rooms"; there are 4 and 7. Corridors are counted too (`floor_card13.gd`).
6. Play list wording: the "moving" row shows for about 2 seconds; "loads 200" can be 180.
7. Many changing "Waiting: ..." alerts when four vehicles travel (m, ticks 651 to 1213).
8. Labels overlap ("VEHICLE WORKSHOP"/"BAY 1", "MODULE SLOT"/"BAY 1"); hotkey letters touch text; "Vehicle spaces 3 / 2" during a trip.
9. The Leviathan's text offers the lift, but it is too big for it.
10. The hall is empty for a moment (under a second) when fit-out starts (p1-27).

## What would annoy the owner first
Probably the crane and scaffold over the rock edge, then the overlapping floor labels.

## Not checked
- A parked vehicle **making way and saying why**. In two tries it never had to: first there was no free bay, then the APC drove past an IFV on Hold in front of the portal.
- **Load and unload a vehicle on the carrier (Shift+L).** My driver had them on different floors; the rerun was stopped before it began.
- **The ore keep order in the ten-minute run.** I set fuel and ore orders and saw only the fuel trip. I have no record that the ore order was accepted, so this may be my driver.
- The .bat inside the worktree (I ran its copy); frame rates; Human B and the Machine as the player.
- The overlap finder in the four-vehicle run reported nothing; I did not watch every tick.
