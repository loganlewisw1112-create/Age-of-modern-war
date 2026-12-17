# LOG-01d-R art review, second submission: freight carrier "Dray" (ad3, 2026-12-16)

Verdict: **REJECT** (narrow; five fixes, all on the sheet's pages, none in the design itself)

Reviewer `ad3`, independent art director. I drew none of this art and had not judged it before. Judged: `docs/g13/carrier/` as it
stood on 2026-12-16 (files dated 19:21-19:22): every page (large, bogie, sequence, goods, steer, facings, lineup, damage, night,
native_1x_check), the composed `carrier_sheet.png` (1900 x 6050) for layout, and 14 of the GIF's 62 frames (0, 5, ... 55, 58, 61) in
`RUN/tmp/ad3/gif_grid.png`. Nearest-neighbour crops in `RUN/tmp/ad3/`: `large_gear_x2.png`, `seq3_7.png`, `dmg_heavy_x3.png`,
`dmg_steer.png`, `winch_ends_x4.png`, `sheet_small.png`. I also read `tools/art/g13_carrier_model.gd` lines 48-49, 160-233 (winch).
Orchestrator's ruling applied: the passenger is the game's own `a_apc`, unaltered, whips standing with the true clearance stated; the
Bulwark is correctly absent.

The design is now grounded and mostly convincing: seven close-pitched SPMT axle lines with paired tyres, a centred APC that clears
both gates, readable chains, binders and chocks, recessed conveyors, both ramps shown working, and numbers that agree everywhere.
At game scale the large views are at or above the detail of the approved portal sheet. It fails on what the text claims but the
pictures do not show (damage, winch) and on page layout faults an owner will see at once. Each is a one-pass fix.

## First-review fixes

| # | Fix | Verdict | Visible proof |
|---|---|---|---|
| 1 | Real photos cited, incl. a tunnel MSV or roof carrier | **PARTLY** (now closable) | RESEARCH.md section 6 lists 5 real photos + 1 vendor render; I opened the SPMT, HETS photos (`RUN/tmp/carr2/ref/spmt1.png` etc.). `msv.jpg` there is a Zollern crawler loader, not an MSV, and RESEARCH.md rightly takes nothing from it. I found and opened real MSV photos (below, ref 5-6); they confirm the drawing's concept (flat deck between two identical ends, rubber tyres, lamps and a sensor head on each end). The artist must cite them (fix A5) |
| 2 | SPMT bogies | **MET** at game scale; detail page weak | `large_gear_x2.png`: 7 axle lines, tyre pairs, yellow swing arms, gaps under one tyre diameter, like the Scheuerle photo. `carrier_bogie.png` explains the mechanism but its parts float (fix A4) |
| 3 | APC centred, clear of gates | **MET** | `carrier_large.png` APC cells and `carrier_sequence.png` 4-6: hull stops well inside both gates; 1.92 / 1.89 m in `sheet_numbers.json`; nothing below deck level |
| 4 | Securing gear readable | **MET** (x3), PARTLY at 1x = scale limit | `large_gear_x2.png` lower: yellow arm, chain, orange binder at the hub, yellow wedge chocks fore and aft. At 1x they are a few pixels, as every approved unit's small parts are |
| 5 | Conveyors not road markings | **MET** | EMPTY large view: three dark recessed channels with link marks, no white dashes |
| 6 | Ramp under the APC (step 3), ramp B (step 7) | **MET** | `seq3_7.png`: APC pitched nose-up on ramp A; step 7 from end B with ramp B down ahead of the nose |
| 7 | Draw winch, lidar, battery bays | **PARTLY: real defect** | Lidar domes (teal dot under each beacon) and battery pods with green lights are visible. The winch is not visible anywhere: `winch_ends_x4.png` (both ends of the EMPTY x3 view at x4) shows gate, curb and tyres only; the model draws it (`_winch`, line 233) where the gate hides it. The EMPTY caption still says "2 winch bays" (fix A2) |
| 8 | Numbers agree; whips | **MET** (whips per ruling) | Cross-section labels, RESEARCH.md section 4 and `sheet_numbers.json` agree: whip 4.30 m / 0.84 m clear (bore 5.14 m there), tower 0.89, station 3.87 / 1.63, mirrors 1.18, lane 0.23 each side, ramp 2.4 m at 19.47 deg = 0.80 m rise, 2.26 m run, 11.24 + 2.26 = 13.50 m |
| 9 | Damage at 1x | **MET in letter, NOT in substance** | `native_1x_check.png` has both damage cells, but "light damage" is indistinguishable from the clean 18-pallet cell beside it (fix A1) |

## Full table

| Criterion | Result | Evidence; shared limit or real defect |
|---|---|---|
| Real-reference grounding | PASS once A5 is done | SPMT x2, HETS, binder, lashing photos opened; real MSV photos now exist (refs 5-6). The concept matches them |
| Silhouette | PASS | Four lamp towers, striped end gates, low open deck; distinct from the maglev car and every unit I know of |
| Detail density | PASS (pages), PARTLY (bogie page) | Large views x3 are denser than the approved portal sheet at the same scale. Bogie cut-away: blocky floating slabs; a real defect only of that page (A4) |
| Materials | PASS | Steel deck, treadplate, painted hazard stripes, cardboard and wrapped pallets, glass beacons; light upper left as elsewhere |
| Working mechanisms, nothing passes through anything | PASS except winch | Ramp, gates, towers, arms, chains, chocks, conveyors shown working; APC inside the gates; arms (tip 1.91 m) pass under the stowage boxes (2.2 m+). Winch invisible (A2). Goods step 1 says "stakes fold flat" but steps 2-3 show the far stakes and rail standing while loading (A6, text) |
| Scale and fit, numbers | PASS | See fix 8; soldier 18 px x3 = about 54 px in the line-up; deck at his hip |
| Readability at 1x | PASS except damage | Empty, goods, APC, ramp-down distinct; damage not (A1) |
| Facings | PASS | 8 yaws at 45 deg; 180-degree pairs differ by lamp colour, correct for a double-ended vehicle |
| Motion plan vs MOTION12 | PASS as a plan; NOT VERIFIED | Roll (4 lugs, `wheel_r_m 0.35`), ride cylinder, bogie swivel planned; `anim12_check.gd --motion` not run; the GIF never shows the carrier travelling, so wheel roll is not seen |
| Damage and night | Night PASS; **damage FAIL** | `dmg_heavy_x3.png`, `dmg_steer.png`: no scorch, no visible flat tyre, no list, no fire, no open battery hatch; heavy damage reads as "parked, ramp down, a few pallets gone". Approved bar: `NEW handoffs\anvil_dropship_handoff\...\a_anvil_drop_facility_rot_0_damaged.png` shows dark scorch blotches, debris and small fires plainly. Real defect, not a scale limit |
| Nothing toy-like, vague, recycled, under-detailed | PASS except the bogie page | Running gear no longer a toy wagon; securing gear concrete. Bogie cut-away looks like loose blocks (A4) |
| Sheet layout | **FAIL** (presentation) | `sheet_small.png`: no title block (item, PROPOSAL, scale) unlike the portal sheet; large empty voids (large views centre gap, line-up lower half, sequence step 7 alone, steering band). `carrier_lineup.png`: the bore circle runs out of the cross-section panel at the bottom; "APC (whips standing)...", "lane 4.26 m" and "0.89 m clear over the outer tower dome" labels sit on the bore wall; portal panel labels cross its frame (A3) |

PARTLY items that are limits shared by approved art (not held against it): securing gear and tyres at 1x are a few pixels; crab and
spin differ only slightly in the iso views (`dmg_steer.png` lower row: tyre ellipses change, subtly), carried by the plan view.

## References really opened

1. `RUN/tmp/carr2/ref/spmt1.png` = Commons `Scheuerle_Fahrzeugfabrik_Self-Propelled_Modular_Transporter.png`: swing-arm bogies, axle lines packed.
2. `RUN/tmp/carr2/ref/msv.jpg` (Commons Zeche Zollern Fahrlader): a crawler loader, not an MSV; correctly unused.
3-4. Not reopened by me beyond what the first review saw: HETS, binder, lashing (listed in RESEARCH.md).
5. https://www.bbt-se.com/fileadmin/_processed_/0/a/csm_5848_MSV2_01_ac37328963.jpg (page:
   https://www.bbt-se.com/en/newsroom/detail/multiservice-vehicle-for-tbm-supply/), saved `RUN/tmp/ad3/ref/msv2.jpg`: real photo of a
   Rowa "rowatrain" multi-service vehicle for the Brenner Base Tunnel TBM: a long low vehicle with a cab at each end, big single tyres,
   white body.
6. https://www.bbt-se.com/fileadmin/_processed_/4/7/csm_5846_MSV_3_01_d6765a2c9a.jpg, saved `RUN/tmp/ad3/ref/msv3.jpg`: the same
   vehicle's flat deck between two end cabs, close-set axle lines, red tail lamps and a round sensor head on the end face.
   (`msv1.jpg` from the same page is a render of train make-ups, not a photo.)
Approved bar opened: `docs/g13/contact/floors/floor_portal_sheet.png`; Anvil `a_anvil_drop_facility_rot_0.png` and `_damaged.png`
(`RUN/tmp/ad3/anvil_dmg_bar.png`).

## Fix list (for the artist)

A1. **Damage that shows.** Light damage: 3-4 dark scorch blotches on deck and skirt, one tyre visibly flat (squashed, darker, the
    deck corner dipped 1-2 px), one tower lamp dark. Heavy: the whole deck listing to the flat-tyre side by a visible 2-3 px, a
    battery hatch hanging open with a black hole behind it, flames and smoke at the hatch, a tower broken off at half height
    with the top lying on the deck, ramp bent (kinked, not lying flat), shed pallets on the floor beside it. Match the scorch and
    fire language of the approved Anvil damaged sprite. Light damage must differ from clean at 1x on `native_1x_check.png`.
A2. **Winch**: show the drum, cable and fairlead in one view where they are seen (an underside or gate-cut-away cell at x3, or the
    bogie page), or drop the winch from the caption and RESEARCH.md.
A3. **Layout**: a title block like the portal sheet's (item, PROPOSAL, scale, soldier = 18 px); close the empty voids; clip the bore
    to its panel (or size the panel to it); move the cross-section labels off the bore wall with leader lines; keep portal labels
    inside or outside its frame, not across it.
A4. **Bogie page**: show the deck plate and side member attached (ghosted or cut), the column from plate to bogie, and a clear gap
    line between the two tyres of the pair so it does not read as one fat tyre; label inner / outer tyre and the turntable.
A5. **RESEARCH.md section 6**: add refs 5-6 above with what was taken (double-ended low deck, end lamps and sensor head, tyres), and
    state plainly that the real MSV is crewed with two cabs and the Dray is uncrewed by choice (Q5).
A6. Goods step 1 caption or art: stakes "fold flat" must match steps 2-3, or say the far stakes stay up.

## Sprite-stage list (does not hold up approval once A1-A6 are done)

- Run `anim12_check.gd --motion`; render a travelling cycle where the 4 lugs turn; make the lugs a full pixel lighter at 1x.
- Crab and spin in iso: exaggerate the bogie angle by 1 px at the wheel ends so the mode reads without the plan view.
- GIF: frame 0 and frame 61 differ in pixels; check the loop seam. Ramp B is seen only from behind in the GIF.
- Whips fold only if the APC art ever gains a folded state (ruling stands; 0.84 m clearance stated).
- Mirrors 0.06 m from the deck edge: keep the tie-down arms from drawing over the mirrors in any facing.
- Sequence and goods cells drift inside their frames (step 5 and 6 off-centre); centre the vehicle in every cell.

## NOT VERIFIED

- MOTION12 compliance (`anim12_check.gd --motion` not run by anyone); wheel roll never shown moving.
- How the carrier looks in the live game (no game run); any Human A vehicle other than `a_apc` against the carry limits.
- Whether the Anvil damaged sprite I used as the damage bar is itself among the owner-approved sheets; I took it from the approved
  Anvil handoff folder named in my brief.
- I did not reopen the HETS, binder and lashing photos; their content is as RESEARCH.md and the first review describe.
