# S2 play review 10 (revc22, independent playtest lead) at 85ee7c6af

**Verdict: REJECT.** The owner's freight list plays through on this build. The look checks found real defects in what the owner will see, though:
- B-290: the Workshop Back Rooms view draws a Leviathan and vehicles that are not on the floor.
- B-291: in the Hall view the real vehicles are drawn far too small for the bays.
- B-292: a carrier held in the lift cabin cannot be seen or selected, and the lift says "at surface".
- B-288: the lift set an IFV down overlapping a parked carrier (A58-type overlap).

The guard stopped this run at 70% of its budget, so some items are NOT VERIFIED (listed at the end).

Build: scratch copy `C:/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/c22/game` (85ee7c6af plus its image cache), run in a real window with its own APPDATA. Driver: `RUN/tmp/revc22/d22.gd`, built by `RUN/tmp/revc22/mk22.mjs` from revc21's d21.gd and `add22.gd`. Runner: `RUN/tmp/revc22/go22.sh`. Logs: `RUN/tmp/revc22/{g,r,x,d,m,e,f,c}.out`. Shots: `RUN/evidence/s2/revc22-shots/`. Look montages (the images I opened): `RUN/evidence/s2/revc22-look-{g,r,r2,r3,x,d,car,e}.png`.

Driver fixes made (from review 9 and the revc21 handoff):
- in_cabin and idle_on now use the sim's own `Floor11.in_cabin` and `waiting_for_lift`.
- Part c opens J from the bunker view. **Fixed:** c.out t1469 "CT pressed=true".
- Part x clears the selection before reading the Storage card. **Fixed:** the floor card was read.
- Part f stages the two-bay vehicle with `park_practice_vehicle`. **Did not work:** see 2d.

## 1. LOOK (screenshots opened and described)
| Item | Result | Evidence |
|---|---|---|
| 1a B-257 gate posts, Leviathan at 4 spots on B3 | Posts **PASS**; top rail **FAIL** (new B-289) | look-g.png (g-02/04/06/08). The near posts stand on the floor in front of the hull, and the rear post is hidden behind the cutter, so the B-257 fix holds. At all four spots, though, the dark top rail between the gate posts is drawn straight across the hull and the cutter disc. The rail sits lower than the Leviathan's roof, so the gate reads as passing through the vehicle. |
| 1b Workshop full floor, four vehicles, four repairs | **FAIL** (new B-290, B-291, B-294) | look-r.png, r2, r3 (r-02, r-03, r-05). **Layout:** the four-bay row under the yellow 32 t crane on the back wall matches the approved wireframe, as do the lift, the drive aisle and the stairs. **Scale (B-291):** in the Hall the IFV, APC, recon car and tank are drawn about one crew-figure tall, tiny inside bays about 3x wider than they are. **Back Rooms (B-290):** the same bays show large vehicles and an MB-10 Leviathan in bays 3+4. No Leviathan is on Bunker 1 B1 (it is on B3; r.out tracks only 76-79). The back rooms themselves show crew and rooms all round. **Repairs:** all four repaired in r.out t2272-4073 at about 45-67 hp per 100 ticks. Three ran at the same time; the tank arrived last, so four at once was never seen. **Card (B-294):** at t2991 the tank's card says "On its way to Bunker 1" and "Repairing" together, before its arrival alert at t2997. |
| 1b Workshop floor card | **PASS (text)** | f.out t2165: "Full Vehicle workshop · running / 4 repair bays · repairs at 150 % / 14 back rooms · Shift+R shows them / Vehicle spaces 0 / 4". The part r crop read the selected tank's card instead (**driver fault**), so the pixels are NOT VERIFIED. |
| 1c Storage full floor and card | **PASS** (with one question) | x-09 (card, 2x crop): 7 lines, all inside the panel, no clipping. The card reads "Full Storage · running", "Holds up to 1600 of each good" and "8 back rooms · Shift+R shows them". Hall (x-10): a rack block, conveyors and staging. Back rooms (x-11): rooms show left and right, but only about 4 of the 8 are visible from View NE. **Question for the owner:** the card says "Vehicle spaces 0 / 0" on the full Storage. |
| 1d Network rows | **PASS (fits)**, wording notes | look-d.png (d-03, d-04). "Fuel B1>B2 x8 / Cancel Order · / carrier coming" is in a smaller font than the button next to it, with a "·" left dangling at a line end. "Cancel Trip / Dray Freight / Carrier > 2, to / portal" wraps to 4 lines and only just fits. In e.out the lift-wait row reads "… > 2, to portal \| MB-10 Leviathan (lift landing)", but those pixels are NOT VERIFIED: crop_text("Dray") cropped the alert line (**driver fault**). |
| 1d Stock page and loading hint | Page **PASS**; tooltip pixels NOT VERIFIED | look-d.png, bottom: the Stock row and its buttons fit, header "STOCK · Bunker 2 · Fuel 10 / 400 · keep 200 · from Bunker 1 · Next: waiting for a carrier." Tooltip text (x.out TIP lines) is clear: "Pick this good. [Hotkey E] \| Fuel 10 / 400 · keep 200 · from Bunker 1 \| Next: waiting for a carrier. \| A carrier loads goods on the portal floor." The driver hovered the Menu button ("save, load"), not a good tile (**driver fault**). |
| 1e Carrier card while held in the lift cabin | **FAIL** (new B-292) | m.out t484 and e.out t376/t1431 "CARDSEL … sel=false" three times. Shots m-03 and e-05 show the lift pit empty on the floor where the cabin waits, with "LIFT · at surface". The alert shows the reason once and fits: "Bunker 1 · Dray Freight Carrier: Waiting: a parked MB-10 Leviathan covers the lift landing." The card itself cannot be opened. |
| 1f Carrier frames: driving, loading, riding | Partial | look-car.png. **Loaded:** the carrier comes out of the Bunker 2 portal with green and white fuel crates, crew at the rail (d-11), and reads well. **Driving on B3 (d-08):** the carrier is seen end-on between its posts, and the "MODULE SLOT" floor label is drawn over its body (new B-293). Also d-08: the empty flatbed on B1 is parked between BAY 1 and BAY 2, with the "WORKSHOP" label touching it. **Riding:** not drawn at all (B-292). |

## 2. PLAY: the owner's list
| Item | Result | Evidence |
|---|---|---|
| Order | PASS | d.out t231: order 83, keep 200 fuel at B2 from B1; ship row "Fuel B1>B2 x8 · Cancel Order · carrier coming" |
| Load, travel, unload | PASS | d.out t1393 DELIVERED: fuel B1 400→210, B2 10→200; Stock "Keep level met." The carrier came out of the portal loaded (d-11). |
| Raid hold and turn back | PASS | c.out t1420 "blocked by a sabotage at tile 18. 1 vehicle stopped"; t1620 "Turned back: the link is blocked." |
| Reopen Link | PASS | c.out t2543 and d.out t901 "Link … is open again." |
| Cancel Trip | PASS | d.out t256/t273 (before the link); c.out t1469 pressed in the link from the J page (the review 9 driver fault is fixed). The carrier is home on B2 with no cargo at t2063. |
| Cancel Order | PASS | d.out t1496: orders {}, the delivered shipment kept |

## 3. Cases not yet verified
| Case | Result | Evidence |
|---|---|---|
| 3a Carrier held in the cabin, then re-ordered to another floor | **PASS** | m.out. IFV held on B4's landing. The carrier was held in the cabin from t412 with "Waiting: a parked IFV covers the lift landing.". Re-ordered to B1 at t502, it arrived at t683 and stood idle at (11.3, 2.6), with no other hull on B1. Floors seen [B2, B1]; on B4 outside the cabin 0 ticks. Shot m-05. |
| 3b Refit with three vehicles incl. a two-bay one | **NOT VERIFIED** (**driver/scenario fault**) | f.out t15 "F STAGED … -> -": `park_practice_vehicle` refuses a two-bay vehicle on a small floor (FullFloor13.fits). The two-vehicle refit did pass: B1 went full at t2051, the IFV and carrier moved off to B2 bays (8.5, 2.6) and (12.5, 2.6), gap 1.5, 0 TOUCH. |
| 3c Both bays full, a vehicle held on the landing | **PASS by rule** (could not be built) | m.out t758/t2559: a move to a full floor's landing is refused with "B2 has 0 free vehicle bays." / "B3 has 0 free vehicle bays."; all four ended IDLE with a named refusal, none stuck |
| 3d Two lift riders sharing the cabin spot | **FAIL** (new B-288) | Not seen in the cabin: at t424 the IFV waited "another vehicle goes first across the hall" (e-05/e-06), so BOTH IN CABIN false. Instead, after Cancel Trip the carrier stepped off at t1519 only to (5.6, 3.5). At t1640 the lift set the IFV down at (5.6, 3.0) overlapping it, gap -0.56. The IFV came back to the same spot at t1741, with 417 TOUCH lines from t1640 to t1861. No pixels were captured. |

Other: c.out has 148 TOUCH lines, not classified (possibly B-284). "Friendly fire!" alerts appear at m.out t414 and f.out t415, cause not looked at. Two Godot processes (PIDs 29240, 26780) are still running after my chain ended (all.done). I am not sure they are mine, so I left them for the orchestrator.

## Bugs logged
B-288 to B-294, in BUGS.md.

## NOT VERIFIED (commands)
- Workshop card pixels: change the part r crop to clear the selection first (as part x does), then `bash RUN/tmp/revc22/go22.sh r`.
- Stock tooltip pixels: in add22.gd stock_tip, pick a tooltip starting "Pick this good", rebuild with `node RUN/tmp/revc22/mk22.mjs RUN/tmp/revc21/d21.gd RUN/tmp/revc22/d22.gd`, then `bash RUN/tmp/revc22/go22.sh x`.
- Lift-wait Network row pixels: use crop_ctl with ["Cancel Trip","lift landing"] in part e, then `bash RUN/tmp/revc22/go22.sh e`.
- 3b refit with a two-bay vehicle: needs a scenario with the Leviathan on a full floor, or a Workshop module on B3. No order path exists; `bash RUN/tmp/revc22/go22.sh f` after the set-up change.
- 3d pixels of the overlap: shoot B3 at t1640-1861 in part e (`go22.sh e`).
- Four repairs at once: send all four before the first arrives (part r).
- c.out TOUCH classification: `grep TOUCH RUN/tmp/revc22/c.out`.
