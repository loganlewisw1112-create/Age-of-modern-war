# S2 play review 3 (revc14), HEAD f7537bb7e (+ uncommitted fixer edits in the tree), g13-s2

**Verdict: REJECT (stage art), mechanics otherwise unchanged from review 2.** One major: B-221, approved Storage FIT-OUT 1/3 art never shows in game. Three minors: B-222 to B-224. Stopped at the 72 % guard nudge, so the sweep and part of the items are NOT VERIFIED (listed below).

How it was played: driver RUN/tmp/revc14/play6.gd (play5.gd + RUN/tmp/revc14/add6.gd), started by RUN/tmp/revc14/go.sh with the .bat's exact arguments, own APPDATA (RUN/tmp/revc14/appdata), one window at a time. Part u = both upgrades with hall+rooms shots, saves fresh/dig/full (u.out). Part s = button sweep (s.partial.out): **every press starts from a fresh load_from of the save, with the Stock page metas cleared, then the same nav; before/after snapshot of page, view, selection, hint, alerts, visible texts, orders, trips, links, floor upgrade states, vehicles.** I closed the window (PID 12152) at the nudge. Shots: RUN/evidence/s2/revc14/.

## Button table (partial: switcher, Bunker 1 B1 small Workshop card, Bunker 1 B2 card)
| Screen | Button / key | Expected (doc / tip) | Seen | Result |
|---|---|---|---|---|
| Switcher | "1" from Bunker 2 | view Bunker 1 | ent 61 -> 39, floor B1 card | PASS |
| Switcher | "2" from Bunker 1 | view Bunker 2 | ent 39 -> 61 | PASS |
| Switcher | current bunker's own button | nothing | NO CHANGE | PASS (no-op) |
| B1 Workshop | Network (click, J) | Network page | page floor -> network, "NETWORK · 2 bunkers · 1 link · 0 trips" | PASS |
| B1 Workshop | Stock (click, D) | Stock page | page -> stock, "STOCK · Bunker 1 · pick a good (Q to U)" | PASS |
| B1 Workshop | Upgrade Floor (click, Sh+F) | upgrade starts | alert "upgrading to a full Vehicle workshop floor, digging. The module still works.", credits/ore spent | PASS |
| B1 Workshop | Clear Module (click, Sh+X), disabled | refusal why | hint/alert "Move the vehicles off this floor first." | PASS |
| B1 Workshop | Prioritize Repair (disabled) | refusal why | "Choose a parked vehicle." | PASS |
| B1 Workshop | Borers / Dig Plans | sub-page | page -> borers / dig | PASS |
| B1 Workshop | Return All Vehicles | vehicles out | "Opening hatch" | PASS |
| B1 Workshop | Send a Squad / Auto Defense / Auto Reinforce / Lockdown / Bore Surface Exit / Rear Stairway / Expand Floor / Surface | G12 actions | each changed text, page or gave a reason (see s.partial.out) | PASS (G12) |
| B1 B2 card | Network (J), Stock (D), Clear Module (Sh+X), Train x3, Deploy, Return, Lockdown, Auto x2, Dig Plans, Expand | as above | all changed state or gave a reason | PASS |
No DEAD button found in what ran. Note: the button text "Rear Stairway\r | 120cr 30or" carries a stray \r (G12 button, not logged). Note: in this save B1 B2 is the Barracks card; the carrier-selected Freight card was next in the queue.

## Stage art in game vs the AD-passed sheets (art OWNER PENDING)
Montages in my scratchpad; the crops I looked at:
- Storage hall dig (revc14-05, -13): small Storage racks, loader, skip and compressor near the north gates. Matches DIG 1/3 and 2/3 hall broadly.
- Storage rooms dig (-07, -15): drilled rooms with the jumbo and loader behind the walls. Matches DIG rooms.
- Storage hall/rooms fit (-17, -19, -21): stocked racks, bridge crane and crushers = sheet FIT-OUT 2/3, from the very first fit tick. FIT-OUT 1/3 never appears (B-221; -17 vs -21 differ only 4107 px, which is animation).
- Storage done hall/rooms (-25, -27): finished floor, no G12 labels. OK.
- Overlay crop crop-revc14-storage-fit-bay-overlay.png: "STORAGE", "BAY 1", "BAY 2" and the orange bay outlines are drawn over the gantry and crusher during fit, and are gone when finished (B-222). The same happens on the workshop dig and fit ("VEHICLE WORKSHOP", BAY 1/2 over the bridge gantry, -33, -45).
- Workshop hall/rooms dig (-33, -35) and fit (-45, -47): match the sheet's DIG (small workshop works, rooms mucked out, booth face) and FIT-OUT (runway, bridge A, girder, booth panels, shops). The workshop manifest maps dig1/dig2 and fit1/fit2 to the same loops, so B-221 does not show there.
- Workshop done (-53, -55): full workshop with gantry. OK.
- Text: alerts overlap the floor info line (B-223, -45 and -53 bottom left).
- No floating parts or z-order faults seen on the stage art itself at this crop size; I did not zoom every frame.
- Row 30 carrier against RUN/evidence/s2/LOG-01d-carrier-contact.png: I looked at the contact sheet only. The in-game loaded-tower crop (part r) did not run. NOT VERIFIED.

## Step lines
| Item | Result | Evidence |
|---|---|---|
| B-142 alert words | PASS: "Bunker 1 · B4: upgrading to a full Storage floor, digging. The module still works.", "Bunker 1 · B4: fitting out. The module stops until it is done.", "Bunker 1 · B4: the full Storage floor is ready.", the same with "Vehicle workshop" for B1 | u.out ticks 124, 920, 1334, 1437, 2620, 3108 |
| Upgrades | Storage dig 124, fit 920, done 1315 (1245 ticks); Workshop dig 1437, fit 2569, done 3108 (1726 ticks); the IFV went to B2 by lift before the fit-out | u.out |
| SHIFT+F refusal | B-224 | u.out tick 124 |
| Check 4 (revb8) | **PASS.** revb8's fa59b92d0 save had not been written to RUN/tmp/revb8: its --dir was cut at the space too, so it sat at C:\Users\logan\Downloads\Age\old_slots.sav (09:35:52Z, revb8's save run; I left it there). I copied it to my scratchpad (no spaces), ran probe8 --mode=old in a clean git archive of HEAD: "OLD old_slots.sav at=243 raid=sent ... -> ran to 1743 raid=done party_left=0 removed_in_sight=0 hit_by_ticks=0 link=open", "PROBE PASS mode=old", 0 SCRIPT ERROR | RUN/tmp/revc14/check4.out |

## OWNER PENDING (never PASS)
Storage and Workshop dig/fit-out stage art in game (rows 31, 31b); the carrier (row 30); the turn-back unload animation; feel; the PROPOSED numbers.

## NOT VERIFIED (successor: start here)
- The rest of the sweep: the carrier-selected Freight card, Bunker 1 B4 and Bunker 2 cards, the B2 B3 vehicle-selected card, the Stock page (Q-U, keep +/-, F, G, Z, Back), the Network page, the dig card and the full-floor cards in both views. play6.gd `--part=s` does them all (fresh, dig and full saves are in RUN/tmp/revc14/appdata). At the speed seen it needs about 25 min, so split specs across runs.
- `--part=r` (turn-back unload crops, Reopen Link through to open) and `--part=v` (the reverse raid from the north edge, a Work Crew right-clicked onto a scout, back-shots logged with the gap since its last shot) are written in add6.gd but were not run.
- The carrier's loaded towers in game vs row 30.
