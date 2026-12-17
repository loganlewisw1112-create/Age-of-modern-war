# LOG-01d-R art review: freight carrier "Dray" contact sheet (ad1, 2026-12-16)

Verdict: **REJECT**

Reviewer `ad1`, independent art director; I drew none of this art. Judged: `docs/g13/carrier/` as it stood on 2026-12-16
(RESEARCH.md plus carrier_large, carrier_facings, carrier_sequence, carrier_goods, carrier_steer, carrier_lineup,
carrier_damage, carrier_night, native_1x_check; carrier_loading_loop.gif with 57 frames at 110/440 ms, eight frames pulled to
`RUN/tmp/ad1/gif_frames.png`; a 3x wheel crop in `RUN/tmp/ad1/wheels_zoom.png`). I did not open carrier_sheet.png itself;
I used the section pages that make it up. I also read `tools/art/g13_carrier_model.gd:45-106` (the wheel code).

The design idea is sound and partly well done: an SPMT-style flat-bed that is the same at both ends, with drive-on
ramps that stow as end gates (as the HETS trailer's ramps stand up at its tail), steer modes, lamp logic, damage and
night states. It fails on rule 4 (G13_SCOPE.md: "Art is researched first", "designs show working mechanisms"). No real
photograph was studied (RESEARCH.md section 6 says so), and the parts the photographs would have fixed are the weak ones:
the running gear reads as a toy wagon, and the load-securing mechanisms are claimed in the text but are not visible.
Also, the loaded APC collides with the stowed ramp. Each of these can be fixed in one pass, listed below.

## Table

| # | Criterion | Result | Visible evidence |
|---|---|---|---|
| 1 | Real-reference grounding | **FAIL** | RESEARCH.md section 6: "I could not open any real photograph or drawing". Rule 4 needs web image research; the owner rejected this before. The photos I opened (below) differ from the drawing exactly where the drawing is weakest: real SPMT axle lines have a pendulum bogie on a swivel turntable with two tyres per side, packed close; the carrier has one bare 0.70 m tyre per side at 1.70 m pitch, with wide empty gaps between |
| 2 | Unique silhouette | PASS | Four lamp towers, striped end gates, low open deck: not a recycled outline and not a plain box. Distinct from the maglev UM-4 vehicle car, which carries the same APC |
| 3 | Detail density next to approved art, same scale | **FAIL** (running gear and underside only) | Deck, gates, pallets and decals are at the density of the maglev car sheet (`docs/g13/maglev/art/sheets/maglev_cars.png`). Under the deck, at x3 (`carrier_large.png`, `wheels_zoom.png`): the wheels are dark discs with a grey hub dot; the swing arms and chrome height rods in the code (`g13_carrier_model.gd` lines 84-86) are practically invisible; there is no bogie, no turntable, no visible power pack. The text claims a 30 t winch at each end and a lidar head per tower; neither can be found in any view |
| 4 | Materials and shading | PASS | Steel deck, treadplate wheel paths, painted hazard stripes, cardboard and white pallet wrap, glass beacons read as different materials; light from the upper left, consistent with the maglev sheet |
| 5 | Working mechanisms, physically believable | **FAIL** | (a) Ramp: the bifold ramp down and stowed is clear (`carrier_goods.png` 1-4, `carrier_sequence.png` 4) - good. (b) Loaded APC: the Bulwark's front plate sits on or beyond the end-A gate line and drops below deck level (`carrier_large.png` bottom-left, `carrier_sequence.png` 5-6, `carrier_lineup.png`); the gate is drawn in front of the plate, so the stowed ramp would pass through the APC. The load is parked against the gate, not centred (an 11.0 m deck carries a 7.3 m hull with about 1.8 m to spare at each end). (c) Sequence 3: the APC "climbs the ramp", but no ramp is seen under it and it looks pasted on at an angle. Sequence 7: "ramp B lowers", but ramp B is hidden behind the APC. (d) Tie-down arms and track chocks: at x3 they are a few yellow pixels at the corners; nothing a player or the owner can read as a hook on a tie-down eye. (e) "Chain lanes" are dashed white lines; they read as road markings, not chain conveyors. (f) Steering: hub swivel is clear only in the plan view; in the iso views straight, crab and spin look almost the same |
| 6 | Scale and fit (Leviathan gallery lane, APC) | PASS, two notes | 3.80 m in a 4.26 m lane, soldier 18 px beside it (`carrier_lineup.png`); the deck comes to the soldier's hip, which is right for 0.90 m. Notes: the cross-section prints "1.03 m clear over the outer tower top" and "APC top 4.17 m, bore 5.60 m above it", while RESEARCH.md gives 1.06 m, 4.18 m and 5.77 m; one set is wrong. The 0.24 m whip clearance is not drawn in the cross-section |
| 7 | Readability at 1x | PASS | `native_1x_check.png`: empty, goods, APC and ramp-down states are each readable. Damage at 1x was not shown; at x2 it is readable but small |
| 8 | Facings | PASS | 8 yaws, 45 degree steps; the 180 degree pairs differ only in lamp colour, which is correct for a vehicle with two identical ends (`carrier_facings.png`) |
| 9 | Motion plan against MOTION12 | PASS as a plan; compliance NOT VERIFIED | MOTION12 section 2 needs something on the wheel that is seen to turn: the model has six tread blocks on each tyre, turned by a `spin` phase (`g13_carrier_model.gd` lines 87-89), a 6-fold pattern that can close a cycle, so `roll {wheel_r_m 0.35, sym 6}` can be met. The chrome height rods allow the required suspension ride. Not shown: any move12 frames; `anim12_check.gd --motion` was not run (RESEARCH.md section 7). At 1x a 7 px tyre with 1 px tread blocks will barely show rotation; see fix 2 |
| 10 | Damage and night states | PASS | `carrier_damage.png`: flat tyre, list, snapped tower, bent ramp, shed load; `carrier_night.png`: white leading lamps, red tail lamps, amber beacons, green battery strip, and they swap with direction |
| 11 | Nothing toy-like, vague, recycled or under-detailed | **FAIL** | Toy-like running gear (item 3), vague securing gear (item 5d, 5e), invisible winch, lidar and power pack (item 3) |

## References I really opened (images, viewed with Read; saved only in `RUN/tmp/ad1/ref/`)

1. https://commons.wikimedia.org/wiki/File:Scheuerle_Fahrzeugfabrik_Self-Propelled_Modular_Transporter.png
   (file: https://thumb.wikimedia.org/wikipedia/commons/thumb/e/ef/Scheuerle_Fahrzeugfabrik_Self-Propelled_Modular_Transporter.png/960px-Scheuerle_Fahrzeugfabrik_Self-Propelled_Modular_Transporter.png)
   Side view of a Scheuerle SPMT under a load: each axle line is a cast bogie hanging from a turntable column, two tyres
   per side, axle lines close together; a power pack and control cab hang off one end.
2. https://commons.wikimedia.org/wiki/File:Robosoon-Dafang_SPMT.JPG
   (file: https://upload.wikimedia.org/wikipedia/commons/0/05/Robosoon-Dafang_SPMT.JPG)
   Unladen SPMT modules: flat deck plate with a deep side member, bogie brackets under every axle line, tyres in pairs,
   the gap between axle lines smaller than one tyre diameter.
3. https://commons.wikimedia.org/wiki/File:A_Fox_NBC-detection_vehicle_is_transported_by_a_HETS_trailer.jpg
   (file: https://thumb.wikimedia.org/wikipedia/commons/thumb/1/11/A_Fox_NBC-detection_vehicle_is_transported_by_a_HETS_trailer.jpg/960px-A_Fox_NBC-detection_vehicle_is_transported_by_a_HETS_trailer.jpg)
   An M1000 trailer carrying a wheeled vehicle: ramps stand upright at the tail, the load sits mid-deck with clear deck
   ahead of and behind it, dual tyres on every axle line.

Searched, not opened: Commons searches for "Palletized Load System flatrack" (returned only PDFs) and roof-support
carriers / underground multi-service vehicles (not searched, out of my web budget). I saw no photo of a tunnel MSV or a
roof-support carrier, so fix 1 rests on the SPMT and HETS photos only.

Approved art I opened as the quality bar: `NEW handoffs\anvil_dropship_handoff\...\docs\g13\anvil_dropship\anvil_fuel_robot.png`
(listed among the handoff's approved design sheets per its HANDOFF.md) and `docs/g13/maglev/art/sheets/maglev_cars.png`
(the sheet is captioned PROPOSAL; whether it was approved I did not check). I did not open the Juggernaut, UGV or portal art.

## Fix list (for the artist)

1. **Study real photographs and cite them.** At least the three above plus one photograph of an underground
   multi-service vehicle or roof-support carrier (e.g. Commons or a maker's press image) and one of a PLS or HETS tie-down
   (chain and binder or hook on a lashing eye). List each image URL in RESEARCH.md section 6 with what was taken from it.
   If the fetch tool still returns text only, download the file to `RUN/tmp/<id>/ref/` with curl and open it with Read, as I did.
2. **Rebuild the running gear as SPMT bogies** (ref 1 and 2). Per axle line and side: a turntable column 0.35 m across
   from the deck underside down to a bogie beam; a pair of 0.70 m tyres side by side (0.25 m wide each, total 0.55 m)
   on that beam; the chrome height cylinder on the column, visible. Cut the axle-line pitch from 1.70 m to about 1.45 m
   and use seven axle lines (or keep six and lengthen nothing) so the gap between tyres is less than one tyre diameter.
   Put 2 px light hub caps and 3-4 tread lugs that are a full pixel lighter than the tyre, so rotation shows at 1x.
   In the crab and spin iso views the bogies must visibly angle (turn the whole bogie and its pair of tyres, not only
   a disc).
3. **Centre the loaded APC and clear the gate.** Set the APC's load position so its front plate stops at least 0.30 m
   (3 px at 1x) inside the end-A stowed ramp; no part of the APC may drop below the deck surface or past the gate line.
   Re-render `carrier_large` (both APC views), `carrier_sequence` 4-7, `carrier_lineup`, `carrier_night` 2,
   `native_1x_check` and the GIF.
4. **Make the securing gear readable** (ref 3 for the look). Tie-down arms: draw each as a 0.15 m wide yellow arm
   about 0.9 m long from the deck edge to the APC's lashing eye, with a dark hook end; in the closed state add a
   chain or strap line (1 px dark with 1 px light links at x2) from arm to eye. Track chocks: 0.4 m tall yellow V
   blocks at both ends of each track, clearly in front of and behind the road wheels. Show the arms open (folded flat
   along the deck edge) in sequence 3-4 and closing in 5.
5. **Make the chain lanes look like conveyors**: replace the dashed white lines with three recessed channels 0.30 m
   wide, dark inside, with a row of light roller or chain-link pixels every 0.25 m; no road-marking white.
6. **Show the ramp under the APC in sequence 3 and ramp B in sequence 7**: pitch the APC to the 19 degree ramp
   angle with its rear tracks on the ramp; in step 7 place the APC so ramp B is seen down on the floor ahead of it.
7. **Draw what the text claims or remove it from the text**: a winch drum (0.5 m drum, cable fairlead at the deck
   end) under each end; a lidar dome (0.2 m, dark glass) on each tower below the beacon; the battery bays as
   distinct hatched skirt panels with their green lights (the "blown battery hatch" damage needs a hatch to blow).
8. **Fix the numbers**: make the cross-section labels and RESEARCH.md section 4 agree (tower clearance, APC top, bore
   height), and draw the whip aerials folded down when the APC is aboard in the tunnel (Q1 default), with the folded
   state shown once on the sheet.
9. Show one damage cell at 1x on `native_1x_check.png`.

## RESEARCH.md section 8: open questions

Art matters, settled here:
- **Q1** Accept the 0.08 m skirt and the tight aerials, on condition of fix 3 and fix 8: the APC rides centred with
  whips folded, and the sheet shows that.
- **Q5** Uncrewed is acceptable for the art. It must then look remote-run: lidar domes and beacons visible (fix 7).
  No cab is needed.
- **Q6** Battery only: then the battery bays must be visible on the flanks (fix 7). No pantograph or pick-up shoe to draw.
- **Q9** No HD or 2x pass until the redrawn contact sheet is approved.

Opinion only, for the orchestrator (not art decisions):
- **Q2** Agree: LOG-01d must measure every Human A ground vehicle against the 3.7 m x 10 m x 3.3 m limits and post the
  list; it also decides what the "one vehicle" order may target.
- **Q3** Leave PROVISIONAL; 30 t is low beside a real tracked APC (often 25-40 t), so set it from the game APC's mass, not
  from the SPMT guess.
- **Q4** Pallets for all keys is fine for slice 2; the bulk/fuel case belongs to LOG-01c.
- **Q7** Accept; 0.23 m per side is drawable, but the sim should forbid passing a stopped carrier in the lane.
- **Q8** Agree: one carrier per lane direction, passing only in bays or the portal chamber.

## NOT VERIFIED
- MOTION12 compliance: no move12 frames exist and `anim12_check.gd --motion` was not run by the artist or by me.
- The owner-approval status of `maglev_cars.png`; the approval of the fuel robot sheet is taken from its handoff's own text.
- Every Human A vehicle other than the APC against the carry limits.
- How the art looks in the live game (no game run).
