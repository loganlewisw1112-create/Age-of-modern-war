# S2 play review 7 (revc19, from revc18's runs), g13-s2, commit 619fa9497

**Verdict: REJECT for the carrier traffic fixes as played.** Two new major A58 bugs:
- **B-255 (major, A58):** a carrier drives through a vehicle that the player has just set driving across its way. `Trips13._still` leaves out every vehicle with a move order, so the carrier's step check does not see that hull. In part c the carrier stepped into and through the released Leviathan for 33 ticks (1049-1082). The worst gap was **-2.119 at tick 1073**. On screen the carrier vanishes under the borer (crops revc18-c-11 / c-12).
- **B-258 (major, A58):** press Cancel Trip while the carrier waits on a lift landing, and the lift still moves it. It then lands by the G12 per-id spot, (6.4, 3.0), on the Leviathan parked at its home bay: gap -0.427, ticks 205-214 (revc19 d.out).

Owner items 1, 2, 3 and 5 pass in state. Cancel Order could not be pressed, because the button was missing (B-259).

The step table rows that say "see Part l/d/r" are answered in those sections below:
- Part l: FAIL low (B-260);
- Part d: owner item 2 PASS, Cancel Trip PASS but leading to B-258, Cancel Order NOT VERIFIED;
- Part r: owner item 5 PASS.

What passed in play at 619fa9497:
- B-243 is fixed: released from the lift landing, the carrier was set down clear (least gap 0.128).
- The Hold right ahead stood the carrier with gap 0.057 and the B-242 lift-drive reason.
- The B-244 reason now shows on the Network row and on the carrier card.
- The held vehicle was never pushed or re-ordered.
- A held carrier does not stutter.
- The raid holds the trip, turns it back and restores the stock.

Art and feel are OWNER PENDING.

## How it was played
- **revc18's runs (not rerun):**
  - RUN/tmp/revc18/a.out: part a, finished, EXIT 0.
  - RUN/tmp/revc18/c.out: part c, partial; it ends at tick 1717, after Cancel Trip.
  - 48 shots in RUN/evidence/s2/revc18-shots/.
  - Driver: scratch `c18/game/c18.gd`.
- **Launch:** the .bat's arguments (`--autostart --autostart-factions=human_a,machine --autostart-stages=10,10 --autostart-options=network13,practice13,practice13_s2`), on Godot 4.7.2 console, windowed.
- **Scratch copy:** revc18's `C:/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/c18/game` was still present. I checked it against the commit before use:
  - `git show 619fa9497:` cmp SAME for trips13.gd, understrike_floor11.gd and presentation/hud/network_page13.gd;
  - all 508 .gd/.tscn/.tres/.json/.cfg paths of `git archive 619fa9497` are present.
- **My runs (unreached items only):**
  - RUN/tmp/revc19/c19.gd is c18.gd with the shot prefix changed, plus parts `l` (the Leviathan's own trip and Cancel Trip, then its parking) and `d` (Cancel Trip on the floor, a full delivery, Cancel Order). Part `r` is revc18's, unchanged.
  - Launch script: RUN/tmp/revc19/go.sh. APPDATA is RUN/tmp/revc19/appdata. One Godot of mine ran at a time.
  - Logs RUN/tmp/revc19/l.out, d.out, r.out; shots in RUN/evidence/s2/revc19-shots/.
- **Overlap** is the game's own `Trips13._box_gap` between the carrier and every vehicle on its floor, measured every frame. TOUCH is printed when the gap is below 0. That is 2-4 lines per tick.

## TOUCH episodes, classified

| # | Run, label | Ticks | Worst gap | Who moved into whom | Class | Seen on screen |
|---|---|---|---|---|---|---|
| 1 | a, `b_released` (IFV 48) | 1128 only (3 frame lines) | -0.053 | The carrier stepped into the IFV as it pulled away | Carrier step (A58), same cause as B-255 | No: one tick, 0.05 tile |
| 2 | c, `a_released` (Leviathan 53) | 1049-1082 (33 ticks, 96 lines) | **-2.119 at 1073** | Both drove; the carrier's own steps drove it into and through the borer | **A58 bug B-255**, with G12 Leviathan movement adding to it | **Yes: the carrier is hidden under the borer** |
| 3 | revc19 d, `d_pre` (Leviathan 53) | 205-221 (19 lines) | **-0.427** (205-214) | The lift set the carrier down **onto the still Leviathan**. Cancel Trip had been pressed at t175 while the carrier stood on B2's landing, but its lift transfer still went ahead. It landed at the G12 per-id spot (6.4, 3.0), and the Leviathan stood at its home, BAYS[0] (8.5, 2.6), with no order | **A58 bug B-258** (the lift lands it on a hull) | Not captured: the overlap was over before the first shot (t230) |
| 4 | revc19 r, `pre` (IFV 48) | 1204-1219 (6 lines) | -0.100 | The IFV was put out of the B1 workshop by its fit-out (lift to B2, t1198). It then drove along y = 3.5 past the **parked, idle** carrier at (8.5, 2.6), which had no trip and did not move | **G12 movement** (dbg23: floor movement has no hull check) | Not captured. At 0.1 tile it is a graze, minor |

No other gap below 0 appears in either log:
- part a: `GAPMIN` has `c_released2` 0.128, `link` 0.316 and `trip2` 0.316;
- part c: no TOUCH line after tick 1082, through to tick 1717.

### Episode 1 (part a, tick 1128)
- **Before:** at tick 426 the IFV was given Hold right ahead of the carrier's B2 lift drive. It stood at (5.5, 2.6605), and the carrier stood at (7.1824, 2.5220) with gap 0.057.
- **Release:** at tick 1123 the player moved the IFV to (15.0, 9.5). At tick 1127 the carrier took its move order back.
- **Tick 1128:**
  - The carrier stepped 0.120 west, to (7.0625, 2.5181).
  - The IFV had driven 1.08 south in 5 ticks, to (5.5, 3.7405).
  - The gap was -0.053.
- **Who moved:** the separating axis is x. The carrier's 0.12 step closed it, since 0.057 - 0.12 is about -0.06. The IFV was moving away and its y extent still overlapped. By tick 1129 the IFV was clear.
- **Cause:** the carrier stepped into the hull of a vehicle that was driving. That vehicle was invisible to its check, because `_moving` is true for any move order and `_still` leaves such vehicles out (trips13.gd:1207-1221 at 619fa9497).
- **Severity:** low on its own, because one tick at 0.05 tile cannot be seen. Its cause is B-255's.

### Episode 2 (part c, ticks 1049-1082)
- **Before:**
  - Leviathan 53 stood in B3's portal lane at (8.3, 0.3), with Hold given by the H key.
  - The carrier stood at the B3 landing (5.6, 3.0): "Waiting: a parked MB-10 Leviathan blocks the way to the portal." (ticks 311-1038, gap above 0).
- **Release:** at tick 1038 the player moved the Leviathan to (15.0, 9.5). That way runs south-east, across the carrier's way to the lane. At tick 1041 the carrier drove.
- **Positions over time (from the TOUCH lines):**

| Tick | Carrier | Leviathan | Gap |
|---|---|---|---|
| 1049 | (6.439, 2.534) | (8.430, 1.081) | -0.001 |
| 1055 | (6.960, 2.040) | (8.500, 1.507) | -0.591 |
| 1061 | (7.469, 1.531) | (8.500, 1.939) | -1.100 |
| 1067 | (7.978, 1.022) | (8.500, 2.371) | -1.610 |
| 1073 | (8.487, 0.513) | (8.500, 2.803) | **-2.119** |
| 1074-1078 | (8.5, 0.398 to -0.082) | (8.5, 2.875 to 3.163) | -1.500 flat |
| 1082 | (8.540, -0.548) | (8.500, 3.451) | -0.866 |

- **Who moved into whom:**
  - The carrier moved (+0.085, -0.085) every tick, a full 0.12 step, and then 0.12 north along x = 8.5.
  - The Leviathan moved +0.072 in y every tick.
  - Each carrier step deepened the overlap: the gap fell by about 0.085-0.10 per tick while the carrier closed on the borer's centre line.
  - The carrier's way from the landing to the lane mouth crosses the very spot where the Leviathan had stood. A still Leviathan would have stood the carrier (step_blocked). Because it had a move order, `_still` left it out and the carrier drove on, through the borer from its south-west side to its north side.
  - The Leviathan's own drive is G12 floor movement, which has no hull-to-hull check (dbg23). It adds to the episode but does not explain it: the carrier steps alone took it inside.
- **Class:** an A58 bug (B-255). A58 says "It never drives through a vehicle", and the `A58.pose` ruling says "Overlap of the carrier hull is never allowed." The ruling's gap >= 0 sentence names still vehicles. Orch must rule whether a driving hull is in scope; I asked (need `A58.moving`).
- **On screen:** crops revc18-c-11 and c-12 are at tick 1069, gap -1.78. Only the Leviathan shows, with its green move line; **the carrier cannot be seen at all.** At 1x the carrier is gone for about 1.7 s and reappears beyond the borer. That looks broken.
- **Correction:** revc18's note "worst gap -0.866 at tick 1082" is the last TOUCH line, not the worst. The worst is -2.119 at tick 1073.

## Steps

| Step | Result | Evidence |
|---|---|---|
| Replay revc17's (c)/(d): Leviathan held on the B3 lift landing | Reason **PASS**; release **PASS** (B-243 fixed in play) | a.out: held from t1203, "Waiting: a parked MB-10 Leviathan covers the lift landing."; BAY1 move at t1897; "Vehicles arrived on Bunker 1 · B3 by lift" t2119, carrier at (5.6, 3.38); `c_released2` least gap **0.128** (t2131); no TOUCH |
| (a) Portal lane | Wait and reason **PASS**; release **FAIL (B-255)** | c.out t311-1038, then episode 2 |
| (b) True Hold right ahead (B-241) | **PASS** | a.out: `CROSS HOLD tick 426 late=false gap 0.0565 ... ahead true`; carrier stood t427, pos changes 0 in both PERF windows |
| B-242 lift-drive reason ("...to the lift") | **PASS** | a.out t427: "Waiting: a parked IFV blocks the way to the lift." in the alert, the carrier card and the Network row |
| Release of (b) | **FAIL, low** (episode 1, B-255 cause) | a.out t1128 gap -0.053 |
| Held vehicle never moved or re-ordered | **PASS** | no BLOCKER CHANGED line before each release in a.out or c.out |
| Leviathan parked centred across both bays (B-249) | see Part l | |
| Owner item 1, standing order | **PASS** | a.out `ORDERS {86: bunker 61, fuel, 200, source 39}`; shot revc18-a-04 |
| Owner item 2, load, travel, unload | see Part d | |
| Owner item 3, raid mid-trip | **PASS in state** | details below |
| Owner item 5, four repairs at once | see Part r | |
| Cancel Trip | refusal in the link **PASS**; a real cancel: see Part d | c.out t1396, details below |
| Cancel Order | see Part d | a.out: `NO BUTTON Cancel Order` with 2 orders, details below |
| Stutter | **PASS** (numbers); feel OWNER PENDING | PERF table below |

### Owner item 3, the raid (a.out)
- At tick 2240 the alert read "Machine forces are sabotaging Bunker 1 - Bunker 2 at tile 18."
- The carrier went into the link at tick 2401.
- At tick 2440 the alert read "Link Bunker 1 - Bunker 2 blocked by a sabotage at tile 18. 1 vehicle stopped. Next: Reopen Link (J)." The trip was held with "Stopped: the link is blocked ahead (sabotage). Waiting."
- At tick 2640 the trip was returning, "Turned back: the link is blocked."
- At tick 3086: "Shipment failed: Turned back: the link is blocked."
- Bunker 1 fuel read 210/400 while the trip was held (t2668) and **400/400** after it (t3216). Nothing was lost.
- Reopen Link was pressed (t3266), and at tick 3650 the alert read "Link Bunker 1 - Bunker 2 is open again."

### Cancel Trip (c.out)
- At tick 1396 the trip was in the link and held. The button read "Cancel Trip | Dray Freight Carrier > 2, held | ..." and showed `disabled=true`.
- Pressing it showed "That trip is in the link: it cannot be stopped now." That is a plain reason: PASS.
- The trip turned back by itself at tick 1560.

### Cancel Order (a.out)
- With one order, the Network card has "T=Cancel Order" (b-network, c-network).
- With two orders (fuel and ammo, t2987), the card's slots hold "R=Keep 200 Fuel B2", "T=Keep 100 Ammo B2", "Y=Fuel B1>B2" and "U=[x]Cancel Trip". There is **no Cancel Order button** (`NO BUTTON Cancel Order`).
- Whether one appears after picking an order row was not tried: NOT VERIFIED.

### Trip 2 after the reopen (a.out)
This is not the owner's item 2 yet.
- Trip 105 reads `"from": 39, "to": 39, "leg13": "source", "route": []`.
- Yet the carrier drove through the link to Bunker 2's B1 (shot revc18-a-31 / a-32, t4318) and back to Bunker 1 B1 (t5004, "Dray Freight Carrier arrived").
- After that, Bunker 2 read "Fuel 10 / 400 · keep 200 · from Bunker 1 · Goods on the way: waiting for a carrier." and Bunker 1 read 400/400.
- The driver's `cargo {}` reads Bunker 1 only. Shot a-32 shows crates on the carrier's deck at Bunker 2, so what it carried is NOT VERIFIED from this log. Part d follows it.

## HUD reason texts seen

| Case | Alert / floor text | Carrier card | Network row (Cancel Trip button) |
|---|---|---|---|
| (b) IFV held ahead | "Bunker 1 · Dray Freight Carrier: Waiting: a parked IFV blocks the way to the lift." (a-07) | "On its way to Bunker 2 · Waiting: a parked IFV blocks the way to the lift." and again "Dray Freight Carrier · to Bunker 2 · Waiting: a parked IFV blocks the way to the lift." (a-09) | "Cancel Trip / Dray Freight Carrier > 2, to portal / Waiting: a parked IFV blocks the way to the lift." (a-11), wrapped over 8 lines |
| Landing (c) | "... Waiting: a parked MB-10 Leviathan covers the lift landing." (a-13) | the same reason, twice (a-15, a-18) | the same reason (a-17), 8 lines |
| Portal lane (a) | "... Waiting: a parked MB-10 Leviathan blocks the way to the portal." (c-06) | the same reason, twice. The card's last line is cut at "A attack-move · S" (c-08) | the same reason (c-10), 9 lines, down to the card's bottom edge |
| Raid | "Bunker 1 -> Bunker 2 · shipment held: Stopped: the link is blocked ahead (sabotage). Waiting." | n/a | "Cancel Trip / Dray Freight Carrier > 2, held / Stopped: ..." cut at the card bottom (a-23, c-14) |

- B-244 is fixed in play: the reason is on the Network row.
- B-250 (the row wraps to about 9 lines) is **confirmed in play** by a-11, a-17, c-10, a-23 and c-14. In a-23 and c-14 the last word is cut at the card edge.
- New, low: **B-256**. The carrier card prints the same reason twice, and its controls line is pushed out of the card.

## Art and clipping (shots against OWNER_REVIEW)
- **c-11 and c-12:** the carrier is hidden under the Leviathan (B-255).
- **a-20, a-21, a-23 and c-14:** the Leviathan's player move to BAY 1, (8.5, 2.6), ended at **(7.3, 2.6)**, as in revc17. There the BAY 1 yellow gate posts and the post line are drawn through the borer's body and cutter disc. This is the second review to see it, so it is logged: **B-257 (low, placement/art)**. Its cause is NOT VERIFIED.
- **a-05 / a-06:** the held IFV stands 0.057 from the carrier's front. At this scale it reads as joined to the carrier's cab. There is no overlap, and the carrier sprite is right.
- **a-27:** the carrier stands alone at B2 BAY 2. Its sprite is clean.
- **a-31 / a-32:** the carrier at Bunker 2's B1 portal mouth is drawn with its tail into the tunnel. Crates show on its deck, so a loaded frame may be in use. That frame is OWNER PENDING against the LOG-01d sheet row.
- **a-02 and c-02:** the parked Leviathan is drawn under the floor's dark rail bar. That is iso depth, not a clip.
- I saw no wrong carrier sprite. The loaded and unloading frames against the approved sheet are OWNER PENDING.

## Stutter (PASS in numbers)

| Window | Speed | p50 / p95 / max ms | Hitches over 50 ms | Ticks/s | Carrier pos changes | Order toggles |
|---|---|---|---|---|---|---|
| idle (a) | 1x | 16.7 / 18.2 / 25.4 | 0 | 20.0 | 0 | 0 |
| (b) held ahead | 1x | 16.7 / 18.3 / 25.9 | 0 | 20.2 | 0 | 0 |
| (b) held ahead | 4x | 16.7 / 18.3 / 25.5 | 0 | 80.2 | 0 | 0 |
| (c) landing held | 1x | 16.6 / 18.2 / 27.5 | 0 | 20.0 | 0 | 0 |
| (c) landing held | 4x | 16.7 / 18.3 / 24.3 | 0 | 80.2 | 0 | 0 |
| portal lane held (part c) | 1x | 16.7 / 17.7 / 29.9 | 0 | 20.2 | 0 | 0 |
| portal lane held (part c) | 4x | 16.7 / 17.6 / 27.2 | 0 | 80.2 | 0 | 0 |
| driving B3 after release | 1x | 16.7 / 21.6 / 73.4 | 1 | 20.7 | 55 | 2 |

- The (b) hold is the step_blocked path (B-241), and its retry runs every ROUTE_RETRY (`route_retry 487`). It held full tick rate at 4x.

## Part l: Leviathan trip, Cancel Trip, parking (B-249): FAIL low (B-260)
From RUN/tmp/revc19/l.out, EXIT 0.
- The Leviathan started at its home, (8.5, 2.6) = BAYS[0], on B3.
- At tick 73 U ("Send to Bunker 2") made trip 83 (`"bays": 2`, stage approach).
- At tick 92 X (Cancel Trip) was pressed at (8.5, 1.664). The trip went to `{}`.
- **LEV PARKED tick 123 B3 at (8.5, 2.6), facing 1.5708.** The B-249 centre is (10.5, 2.6), so the centre park is not used when a trip is cancelled on its own floor.
- At this facing the landing is still free: `Trips13.lift_landing` returned (5.6, 3.5). B-249's liveness failure was not seen here.
- Shot: revc19-l-01 / l-02.

## Part d: Cancel Trip on the floor, full delivery, Cancel Order
From RUN/tmp/revc19/d.out, EXIT 0.
- **Cancel Trip on the floor: PASS in state, but it leads to B-258.**
  - At tick 168 the trip stood on B2's lift landing (5.6, 3.0), stage lift, shipment assigned. The button read "Cancel Trip | Dray Freight Carrier > 2, to portal" (disabled=false).
  - At tick 175 the alert read "Shipment failed: Trip cancelled."; trips 0, shipments 0. B1 fuel stayed 400.
  - Then at **tick 205** came "Vehicles arrived on Bunker 1 · B3 by lift": the carrier was set down at (6.4, 3.0) on the home Leviathan, gap -0.427 (episode 3).
  - It drove off at tick 220 only because the standing order started a new trip, 93.
- **Raid:**
  - At tick 380 the link was blocked. The alert read "Shipment failed: The link to Bunker 2 is blocked." and "Bunker 1 · Dray Freight Carrier: trip cancelled. The link to Bunker 2 is blocked."
  - Reopen Link was pressed; at tick 798 the alert read "...is open again."
- **Owner item 2, load at the portal, travel, unload: PASS in state.**
  - Trip 99 ran the source leg (`from 39 to 39, leg13 source`, at the B3 portal (9.5, -5.2)), then the dest leg.
  - At tick 851 the shipment was `loading`, goods `{fuel: 190}`, and B1 fuel 400 -> 210.
  - At tick 1009 it was `moving` in the link.
  - At tick 1258 it was at Bunker 2 B1 with fuel 190 on board.
  - At tick 1292 it was `unloading`, `delivered: true`, and **B2 fuel 10 -> 200**. The Stock page read "Fuel 200 / 400 · keep 200 · from Bunker 1 · Keep level met." (shot d-13).
  - So revc18's trip 2 (`from 39 to 39, source`) was this source-then-dest pattern. Its B2 fuel staying at 10 is most likely because it served the ammo order (crates in a-32). NOT VERIFIED.
- **Cancel Order: NOT VERIFIED, and FAIL low (B-259).**
  - Before the trip, the card had "T=Cancel Order" (ct2-network).
  - After the delivery (t1371) the card read "R=Keep 200 Fuel B2", "T=Fuel B1>B2", "Y=[x]Cancel Trip | ... to bay". There was **no Cancel Order button** (`NO BUTTON Cancel Order`), with only 7 slots in use and no reason given.
  - revc18's two-order case was the same. Cancel Order was never pressed in any run.
  - Command to reach it: in c19.gd part d, press `Cancel Order` at `CT2 before` instead of `Cancel Trip`, then run `bash RUN/tmp/revc19/go.sh d`.
- Shots revc19-d-01 to d-15. I did not open them (budget), so their art is OWNER PENDING and unexamined.

## Part r: owner item 5, four damaged vehicles repaired: PASS in state
From RUN/tmp/revc19/r.out, revc18's part r unchanged, EXIT 0.
- **Workshop:** the full Vehicle workshop floor on Bunker 1 B1 went dig (t58), fit (t1198), ready (t1732). It took 1666 ticks.
- **Damaged:** `DAMAGED [[76 ifv 180/450], [77 a_apc 208/520], [78 a_recon_car 120/300], [79 a_old_tank 328/820]]` on Bunker 2. Each was sent with U ("Send to Bunker 1").
  - One send of 78 was refused with "The portal floor is busy: wait for the vehicle ahead." It went on the second try.
- **Arrivals at B1:** 2241, 2429, 2605 and 2989.
- **Repairs ran side by side:**
  - at t2472, 76 and 77 were both gaining HP;
  - by t2872, 76 and 78 were full and 77 was at 478.7/520;
  - **ALL REPAIRED tick 4072**.
- All four were never under repair on the same tick, because they arrived over 750 ticks. At most three overlapped.
- Shots revc19-r-01 to r-03 were not opened. Their art and feel are OWNER PENDING.

## Bugs (logged in BUGS.md)
- **B-255 (major, A58):** the carrier drives through a vehicle that has a move order (`_still` leaves it out). Episodes 1 and 2.
- **B-256 (low, HUD):** the carrier card gives the trip reason twice, and the controls line is cut (a-09, a-15, c-08).
- **B-257 (low, placement/art):** a Leviathan ordered to BAY 1 stops at (7.3, 2.6), across the BAY 1 gate posts, which are drawn through its body.
- **B-258 (major, A58):** after Cancel Trip during a lift wait, the lift still moves the carrier and lands it by the G12 spread on a still hull. Episode 3.
- **B-259 (low, HUD):** the Cancel Order button is gone from the Network card while a shipment row is listed, with no reason.
- **B-260 (low, placement):** after Cancel Trip, a Leviathan parks at BAYS[0], not B-249's centre (10.5, 2.6).

## OWNER PENDING (never PASS)
- Carrier loaded and unloading frames against the LOG-01d row (a-32 shows crates).
- How it feels to wait behind a held vehicle.
- The 8-9 line reason on the Network row (B-250).
- The revc19 d, l and r shots, which I did not open.
- The pace of the four repairs.

## NOT VERIFIED
- Pressing Cancel Order (no button when it was needed; the command is above).
- Whether a Cancel Order button appears after picking an order row.
- What revc18's trip 2 carried.
- A58 scope for driving hulls: need `A58.moving` posted to orch.
- B-251 (a third vehicle with a Workshop Wing) in play.

## Process notes
- I did not rerun revc18's parts a and c. My runs covered only what had not been reached (parts l, d and r).
- I opened revc18's crops, rows and four full shots as contact sheets (RUN/tmp/revc19/crops1.png, rows1.png, full1.png, zoom1.png).
- The guard nudged at 70 %. This review was drafted before my runs ended.
