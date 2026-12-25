# S2 play review 4 (revc15), g13-s2, HEAD f4ea85f43 then b6a013131 (+ uncommitted fx78 sim/systems/trips13.gd, practice13.gd)

**Verdict: REJECT for these parts, but only because they are incomplete.** The button sweep is finished and found **no DEAD card button**. One key in the play-list flow does nothing: **J on the Stock page (B-227, minor)**. There are four minors or lows on words, tooltips and the unload picture (B-228 to B-231). The watch items that matter most did not finish before the 71 % guard nudge: the link reopening through to the end, the reverse raid and the Work Crew attack. They are NOT VERIFIED (see the end).

How it was played: revc14's driver copied to RUN/tmp/revc15/play7.gd. The copy changes four things, and the play logic is otherwise the same:
- output goes to RUN/evidence/s2/revc15/;
- a `--specs=` filter runs part s in batches;
- part r crops the carrier on each new phase and logs the Network texts and shots while reopening;
- extra nav keys (`dot`, `U`, `F`) for the Stock page specs.

Saves: RUN/tmp/revc14/appdata (revc14_fresh/dig/full.sav). Launcher: RUN/tmp/revc15/go.sh, with the .bat's exact arguments and every path quoted. One window at a time, and each launch ran from the current tree; the HEAD is in the first line of each .out. Every press starts from a fresh load_from with the Stock metas cleared, then the same nav, with a before/after snapshot. I closed my last windows (PIDs 37192, 10516) at the nudge.

Outputs: tmp/revc15/sA.out (card screens), sB.out (Stock, Network), sC.out (dig and full floors), sD.out (Stock J/U/keep, cut off by the nudge), r.out, v.out. 0 SCRIPT ERROR in all of them.

## Button table (merged with revc14)
Result legend:
- PASS: the state or page changed as expected, or the button refused with a reason.
- NO-OP OK: the button made no change and none was expected.
- DEAD: no change where one was expected.

| Screen | Button / key | Expected (doc / tip) | Seen | Result |
|---|---|---|---|---|
| Switcher | "1" from B2, "2" from B1, own button (revc14) | switch / nothing | as expected | PASS |
| B1 Workshop small (revc14) | Network J, Stock D, Upgrade Sh+F, Clear Sh+X (dis), Prioritize Repair (dis), Borers, Dig Plans, Return All, G12 actions | as doc | all changed or gave a reason | PASS |
| B1 B2 Barracks + carrier parked (revc14 partial, revc15 full) | Train Rifle/Breach/Officer | train or reason | "Barracks quarters are full. Deploy a squad first." / supply cap alert | PASS |
| same | Network J (click, key) | Network page | page floor -> network | PASS |
| same | Stock D (click, key) | Stock page | page -> stock | PASS |
| same | Clear Module Sh+X (dis) | reason | "Move the vehicles off this floor first." | PASS |
| same | Return All Vehicles / Deploy Infantry (4) / Auto Defense / Auto Reinforce / Lockdown / Rear Stairway / Bore Surface Exit / Expand Floor / Dig Plans / Surface | G12 | each changed text, page or state ("Opening hatch", troops 4->0, "Auto Defense On", "Blast doors sealed", boring started -300 cr, excavation started, page dig, surface) | PASS |
| **Freight card (carrier selected, B1 B2)** | Send to Bunker 2 U (click, key) | trip starts | "On its way to Bunker 2 · driving to the portal", Cancel Trip appears | PASS |
| same | Return Vehicle | vehicle out | "Opening hatch", vehicle spaces 1/2 -> 0/2 | PASS |
| same | Attack Move / Stop / Hold | unit orders | only the clock changed (idle carrier; the attack-move cursor was not captured) | NO-OP OK (not proven) |
| same | Network J, Stock D, Clear Sh+X (dis), Train x3, Deploy, Auto x2, Bore, Rear Stairway, Lockdown, Dig Plans, Expand, Surface | as above | as above | PASS |
| B1 B4 small Storage | Disable Storage | off | "Disabled", "Enable Storage" | PASS |
| same | Upgrade Floor Sh+F (click, key) | upgrade starts | "Bunker 1 · B4: upgrading to a full Storage floor, digging. The module still works." -700 cr -50 ore | PASS |
| same | Clear Module Sh+X (click, key) | clear | "Bunker 1 · B4: module cleared, 50 credits, 7 ore back." | PASS |
| same | Lower Nearby Vehicles (dis) | reason | "Move an idle friendly ground vehicle near the entrance." | PASS |
| same | Send a Squad Here / Survey Next Floor / Network / Stock / others | G12 | changed or reason | PASS |
| B2 B2 small Storage | Disable, Upgrade Sh+F (click, key), Clear Sh+X (dis, vehicles), Return All, Service Template, Network, Stock, G12 set | as doc | "Bunker 2 · B2: upgrading to a full Storage floor ...", "Move the vehicles off this floor first.", Service Template built power + workshop modules | PASS |
| B2 B3 unfitted floor | Vehicle Workshop / Storage / Security / Barracks / Power / Air | build module | e.g. Storage: "B3 · Storage", -88 cr -15 ore | PASS |
| same, vehicle selected (recon car) | Send to Bunker 1 U (click, key) | trip | "On its way to Bunker 1 · driving to the portal | Damaged: park it on a Workshop floor" + Cancel Trip | PASS |
| same | Return Vehicle | out | "Opening hatch" | PASS |
| same | Attack Move / Stop / Hold | orders | clock only (idle unit) | NO-OP OK (not proven) |
| **Stock page B2 (no row picked)** | Q W E R T Y (click, key) | pick row | header -> "STOCK · Bunker 2 · Salvage 0 / 400 · No keep level: press . to set one." (etc.), keep buttons appear | PASS (x12) |
| same | U (no food) | doc: Food row only with food | 6 rows, no Food row; U does nothing, no reason; header still says "(Q to U)" | PASS for the doc rule; B-228 words |
| same | Back D (click, key) | floor card | page stock -> floor | PASS |
| same | **J** | doc step 2/3: "Press J" | page stays Stock | **DEAD per play list (B-227)** |
| Stock B2, Fuel picked | E again | nothing | clock only | NO-OP OK |
| same | Keep +100 . (click, key) | keep 100 | "Fuel 0 / 400 · keep 100 · from Surface · Next: goods come down from the surface.", order 83 made | PASS |
| same | Keep -100 , (dis) | reason | "There is no keep level to lower." | PASS |
| same | From Surface F (click, key) | cycle source | "From Bunker 1" | PASS |
| same | To Bunker 1 G (click, key) | where next load goes | meta set to Bunker 1; label unchanged (only one other bunker) | NO-OP OK |
| Stock B2, keep 200 set | Keep -100 , enabled; Ship 1 Load Z (dis) | lower / ship | seen enabled / disabled on the SCREEN line; the presses were cut off by the nudge | NOT VERIFIED |
| Stock B1 full (1600) | Q-Y, Back | as above | headers "x / 1600" | PASS |
| **Network page** | Bunker 1 Q / Bunker 2 W (click, key) | open bunker | page -> that bunker's floor card | PASS |
| same | Line Link E (dis) | reason | "Park an Atlas-class borer on B3, the floor of this link's portal." | PASS |
| same | Back | floor card | PASS | PASS |
| same | Reopen Link | crews clear, "Reopening NN%" | not reached (see watch 2) | NOT VERIFIED |
| **Dig card, B1 B4 Storage digging (hall and rooms)** | Cancel Upgrade Sh+C (click, key) | refund | "Bunker 1 · B4: upgrade cancelled, 611 credits, 131 ore, 152 timber back." | PASS |
| same | Clear Module Sh+X (dis) | reason | "Finish or cancel the upgrade first." | PASS |
| same | Back Rooms / Hall Sh+R (click, key) | toggle view | view hall <-> rooms | PASS |
| same | Disable, Network, Stock, Lower (dis), Squad, Survey, Auto x2, Bore, Dig Plans, Expand | as above | changed or reason; the info line shows "digging the back rooms 9 %" | PASS |
| **Full Storage B1 B4 (hall and rooms)** | Clear Module Sh+X | refund | "Bunker 1 · B4: module cleared, 400 credits, 82 ore, 87 timber back." | PASS |
| same | Switch Off Sh+O (click, key) | shut down | "Bunker 1 · B4: floor switched off." | PASS |
| same | Disable Storage | off | "Disabled ... Full Storage · running" | PASS (words B-230) |
| same | Back Rooms / Hall Sh+R | toggle | PASS | PASS |
| **Full Workshop B1 B1 (hall and rooms)** | Borers | page | "B1 · BORERS · built in a Vehicle Workshop bay" | PASS |
| same | Clear Module Sh+X | refund | "module cleared, 640 credits, 147 ore, 137 timber back." | PASS |
| same | Switch Off Sh+O | shut down | "floor switched off." / info "Online ... shut down" | PASS (words B-230) |
| same | Back Rooms / Hall, Network, Stock, G12 set | as above | PASS | PASS |

Tooltips: every S2 button has one. "Dig Plans", "Surface | return", "Attack Move", "Stop" and "Hold" have none (B-231, G12 buttons).

Note: after Bore Surface Exit, Survey Next Floor and Expand Floor succeed, the hover hint shows the now-disabled button's reason, for example "This floor already has a breakthrough or a boring job." after boring has started. That is G12 behaviour and I did not log it. The "Rear Stairway\r" stray \r is still there (revc14 note).

## Watch lines
1. **Turn-back unload** (r.out; crops revc15-04 to -15, montage revc15-montage-r-crops.png). This run is on HEAD b6a013131 with fx78's trips13 edit.
   - Raid: alert "Machine forces are sabotaging Bunker 1 - Bunker 2 at tile 18" at tick 520.
   - in_link 677, then held 720: "Stopped: the link is blocked ahead (sabotage). Waiting.", and the blocked alert names "Reopen Link (J)".
   - returning 920: "Turned back: the link is blocked."
   - On B3 the carrier sits at the portal mouth with the ramp down. Its stack shrinks over 4 crops: several tan, white and green crates (tick 1000), then fewer (1074), one crate (1110), empty (1146). It then drives off with the deck empty, goes up by lift to B2 (1418) and parks (1454).
   - "Shipment failed: Turned back: the link is blocked." at 1433. B1 fuel ended at 400 (none lost).
   - Fault: stock already reads 400 at tick 1000 while crates are still on the deck (B-229).
   - Carrier route: on B3, crops 11 to 13 (ticks 1256-1330) show it passing right beside the parked borer's cutter head; in crop 13 the disc touches the carrier's right end. This is B-219 territory and fx78 is changing it, so I did not re-log it.
2. **Link reopening to the end: NOT VERIFIED.** The driver pressed J while on the Stock page, and nothing happened (B-227, the same as the sweep). So "Reopen" was never pressed: "NO BUTTON Reopen". The link stayed `blocked` (hp 600) and the run went on at 2x until the Machine AI destroyed Bunker 1. At tick 17570 the link went `severed`, then was removed: "A link was lost: a bunker at its end was destroyed.", ": 200 ammo lost (destroyed).", "Lost: Work Crew".
   - The "Reopening NN%" row text was **not seen**.
   - I patched play7.gd to press Back before J, but the rerun did not happen before the nudge.
   - Word note: the alert at tick 17617 reads "No open link from Bunker to Bunker 2: reopen Bunker - Bunker 2" (the bunker name is empty after it was destroyed). Not logged.
3. **Reverse raid** (SLICE2_PLAY step 3: the party comes from the north edge (15,2) when Bunker 2's goods are kept at Bunker 1). v.out: in the fresh match Bunker 2 holds no goods ("NO REVERSE GOOD"), so part v could not set it up. I patched play7.gd to stock Bunker 2 salvage from the surface first. The rerun did not happen. NOT VERIFIED.
4. **Work Crew ordered to attack the scouts:** part v, not run. NOT VERIFIED.
5. **Carrier loaded towers vs row 30** (revc15-compare-row30-loaded.png). The in-game crop is the carrier at the B3 portal during the turn-back unload, set beside the contact sheet's loaded row and ramp-down row.
   - In game the deck is half-loaded at the rear: 2 tiers of tan, white and green crates. The yellow side rail and the posts are there, and ramp A is down.
   - It matches the sheet's ramp-down frame: the front towers are dropped and the rear tower cap shows.
   - I did not get a clean crop of the fully loaded, towers-up frame inside the link, because my phase crops fire on new phases only and to_portal starts empty.
   - Art is OWNER PENDING.

## OWNER PENDING (never PASS)
- The carrier, loaded and unloading (row 30).
- The turn-back unload animation and its timing.
- Stage art: rows 31 and 31b (fx79 changed it after revc14).
- Feel.
- The PROPOSED numbers.

## NOT VERIFIED (successor: start here)
- Part r rerun with the patched RUN/tmp/revc15/play7.gd. It presses Back then J, then Reopen, and logs NETTXT and Network shots: check that the row reads "Reopening NN%", that no reopen alert fires, and that the link opens at the end. Run: `bash "RUN/tmp/revc15/go.sh" r r2 ""`.
- Part v rerun (patched to stock Bunker 2 salvage from the surface first): the reverse raid from the north edge, then the Work Crew right-clicked onto a scout and the BACKSHOT gaps. Run: `bash "RUN/tmp/revc15/go.sh" v v2 ""`.
- Stock with a keep set: the Keep -100 and Ship 1 Load (Z) presses, and the source cycled to Bunker 1. Specs stock-b2-fuel-keep and stock-b2-fuel-keep-fromB1 were cut off by the nudge.
- A clean crop of the fully loaded carrier with its towers up.

New bugs: B-227 (minor), B-228 (low), B-229 (minor), B-230 (minor), B-231 (low).
