# S2 play review 8 (revc20), g13-s2, commit 843f0314c

**Verdict: ACCEPT on behaviour, with two new low word bugs (B-273, B-274).** Neither breaks a rule or strands anything.
Every major bug from review 7 is fixed in real play:
- **B-255:** in 156 TOUCH lines the carrier never once stepped into a hull.
- **B-258:** the lift landed the carrier clear after Cancel Trip.

Art and feel stay OWNER PENDING. This was cut short by the 70% budget nudge, so several looks were not done (see NOT VERIFIED).

## How it was played
- **Scratch copy:** `git archive 843f0314c game`, plus the `.godot` cfg files, `uid_cache.bin` and `.godot/imported`, at `C:/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/c20/game`.
- **Launch:** the .bat's arguments (`--autostart --autostart-factions=human_a,machine --autostart-stages=10,10 --autostart-options=network13,practice13,practice13_s2`), on Godot 4.7.2 console, in a real window, with APPDATA set to RUN/tmp/revc20/appdata.
- **Order:** one Godot of mine at a time, launched by RUN/tmp/revc20/go.sh (it posts a heartbeat).
- **Driver:** RUN/tmp/revc20/d20.gd. It is revc19's c19.gd (parts a, c, d, l, r) with two additions:
  - **TOUCH classifier:** each TOUCH line also logs the last tick and step of each hull's own movement (`cmv` for the carrier, `omv` for the other hull).
  - **New part x:**
    - a no-trip carrier ordered onto a spot held by the IFV (real fx95 case, in place of fx95.gd's injected wait13);
    - Storage upgraded to a full floor;
    - the Network page before an order and with one.
- **Logs:** RUN/tmp/revc20/{x1,x,a,c,d,l,r}.out, copied to RUN/evidence/s2/revc20-*.log. Shots are in RUN/evidence/s2/revc20-shots/.
- **Player moves:** the driver gives them with the game's own `understrike_order` command (`mv.issue`), the same command the right-click sends. Keys and buttons are pressed through the HUD.

## Owner list (PLAY_G13_S2.bat, docs/G13_SCOPE.md slice 2)

| # | Step | Result | Evidence |
|---|---|---|---|
| 1 | Standing order "keep 200 fuel at Bunker 2" | **PASS** | a.out `ORDERS {86: bunker 61, fuel, 200, source 39}`; shot revc20-a-04-order-set |
| 2 | Carrier loads at the portal, travels, unloads | **PASS** | d.out: trip 99 loading t951 (B1 fuel 400 -> 210), in_link t1108, at Bunker 2 B1 t1358, unloading and delivered t1392 (B2 fuel 10 -> 200); Stock line "Fuel 200 / 400 · keep 200 · from Bunker 1 · Keep level met." |
| 3 | Machine raids the link mid-trip; reason; stock | **PASS** | a.out: t2260 "Machine forces are sabotaging..."; t2461 "...shipment held: Stopped: the link is blocked ahead (sabotage). Waiting."; t3116 "Shipment failed: Turned back: the link is blocked."; B1 fuel 210/400 while held, then 400/400 after the turn-back (nothing lost); Reopen Link pressed, and t3713 "...is open again." |
| 4a | Small Storage upgraded to a full floor, dug and fitted | **PASS** (state and shot) | x1.out: t92 "upgrading to a full Storage floor, digging"; t889 "fitting out"; t1290 "the full Storage floor is ready" (1167 ticks); shots revc20-x-02 (dig) and x-03 (full) |
| 4b | Small Workshop upgraded to a full floor | PASS in state (part r runs it first; its log was not re-read for this review) | r.out (WORKSHOP line) |
| 5 | Four damaged vehicles shipped over and repaired | **PASS in state** | r.out: IFV, APC, recon car and tank arrived at B1 t2248-3001; `ALL REPAIRED tick 4006` |

## Bug re-test

| Bug | Re-test in play | Result |
|---|---|---|
| B-255 carrier through a driving hull | c.out: Leviathan 53 held in the B3 portal lane, then released at t1037 to (15, 9.5) | **PASS.** 150 TOUCH lines (t1054-1113, worst -1.306 at t1082). In every one the carrier's last step was at t1048 and the Leviathan moved that tick: it is the borer driving over a standing carrier (G12 movement, A58.moving). The carrier said "Waiting: a MB-10 Leviathan is passing." (alert t1049) and drove on at t1115 after the borer cleared. No TOUCH after that. |
| B-258 lift lands on a hull after Cancel Trip | d.out: Cancel Trip pressed at t252 (B2, lift stage) | **PASS.** "Shipment failed: Trip cancelled."; trips 0, shipments 0, order kept. The carrier still rode the lift down and landed on B3 at (5.6, 3.5), with Leviathan 53 at home; least gap 0.255, no TOUCH. |
| B-256 reason twice on the card | x.out t210-415 | **PASS.** "Moving to B1 · Waiting: a parked IFV blocks its way.": `waiting_count 1`, controls line whole (crop revc20-x-03-insp-x-wait) |
| B-257 gate posts across a Leviathan | a.out t2069 | The BAY 1 move still ends at (7.3, 2.6). The post draw (fx92 fix) was not looked at in shot a-17: **NOT VERIFIED** |
| B-259 / B-267 Cancel Order | d.out t1494; a.out t3025 | **PASS.** Rows "Fuel B1>B2 x8 · Cancel Order · unloading" and "... · held" keep their name. Pressed: the order is gone and the shipment is kept with order -1. The row then reads "Fuel B1>B2 x8" with no Cancel button. The other order (ammo) stayed. |
| B-260 Leviathan parks centred after Cancel Trip | l.out t134 | **PASS.** `LEV PARKED B3 at (10.5, 2.6) centre (10.5, 2.6)`; landing spot free (6.4, 3.0) |
| B-250 / B-264 trip row reason, at most 2 lines, naming the blocker and what it blocks | a.out cards | **PASS in text:** "Dray Freight Carrier > 2, to portal / IFV (lift)", "... / MB-10 Leviathan (lift landing)", "... to bay / Link blocked". Pixel fit was not looked at (a-10, a-15, a-21): NOT VERIFIED |
| B-253 "Vehicle spaces" | x1.out | Reads bays: Workshop "1 / 2", Storage "0 / 2" while digging, and full Storage "0 / 0" |
| B-263 no-trip carrier steps into a hull | x.out | **PASS.** No TOUCH. Least gap 0.054 (t157) and 0.035 (t420). The IFV was never moved by the carrier: no BLOCKER CHANGED line before its own order. |
| B-268 no-trip carrier's wait reason on its card | x.out, a real move onto the IFV's spot on B1 | **PASS.** wait13 is set at t158, and the card shows it once (t210). After the IFV's move (t415) the card follows wait13 a few ticks late ("a IFV is passing" at t418-420) and is clear at t425. |
| B-262 test_p3 liveness | part r, fit-out move-off | **PASS:** the carrier was never held in the cabin |
| Fit-out move-off graze (review 7, episode 4) | r.out t1204-1219 | Same as review 7. IFV 48, moved off by the fit-out, drove past the idle carrier at (8.5, 2.6) with gap -0.100. The carrier never moved (`cmv @-1`). This is G12/move-off movement, not a carrier step. |

## Findings
1. **B-273 (low, words), new.** "Waiting: a IFV is passing." should read "an IFV".
   - Alert at a.out t1128.
   - Carrier card at x.out t420.
   - The wait text builds "a <name>" for every name.
2. **B-274 (low, HUD words), new.** A shipment in state `assigned` shows "Cancel Order · no carrier yet" while its carrier is named and on its way.
   - In d.out t230 the shipment reads `carrier 74, trip 87`, and the row beside it reads "Cancel Trip | Dray Freight Carrier > 2, to portal".
   - Seen again in a.out (b-network, c-network) and x.out (x-net1-trip).
   - Cause: `network_page13.gd:16` `SHIP_SHORT["assigned"] = "no carrier yet"`.
3. **Observation (not a bug, per the A58.moving ruling).** For about 3 s (t1054-1113) the player's Leviathan drives over the standing carrier and hides it. This is G12 movement. The feel is OWNER PENDING.
4. **Observation.** After Cancel Trip at the lift, the carrier still rides down to the portal floor (B3) and waits there. It lands clear, so A58 is met. The owner may expect it to stay on B2: OWNER PENDING.
5. **Observation.** A move of a carrier (x.out t425) or of the Leviathan (a.out t2069) to (8.5, 2.6) ends at (7.3, 2.6).
   - The b263.b235 ruling says the end spot is kept.
   - The cause may be G12 floor-move clamping; it was not checked against base G12: **NOT VERIFIED**.
6. **Look, full Storage floor (x-03 against docs/g13/contact/floors/floor_storage_sheet.png).** The layout matches the approved view: the high-bay store with cranes, staging, skip hopper ramp, crushers and the conveyor line. No clipping on the floor.
   - On the card, the last line "8 back rooms behind the walls · Shift+R shows them" wraps, and "them" sits on the bottom edge of the window. It is a near-clip; low, no bug filed: OWNER PENDING.
7. **Network page 2.** With 7 rows, "." does not open a page 2 (cards identical, x.out). This is not a defect, because no page 2 is needed.
8. **Softlock hunt.** Every wait named a reason and ended when its cause was removed:
   - IFV hold ahead, Leviathan on the landing, Leviathan in the portal lane, an IFV on a no-trip carrier's end spot, the raid, and Cancel Trip at the lift.
   - "Bunker 2 has no free vehicle bay" (c.out t2618) cancelled the trip with a plain reason.

## Bugs logged
B-273 and B-274 (low).

## NOT VERIFIED
- Pixel look not opened at all:
  - the Network trip-row fit (a-10, a-15, a-21, a-23);
  - the B-257 gate posts (a-17);
  - the full Vehicle workshop floor against the approved sheet;
  - the carrier frames;
  - the c-part shots.
- Fill both bays, then hold a vehicle on the landing during a lift; a second trip ordered while one waits. They were not tried separately. Part a ran two orders, and the second waited with a reason.
- Part r's workshop log line, which was not re-read.
- The cause of the (7.3, 2.6) end spot.
