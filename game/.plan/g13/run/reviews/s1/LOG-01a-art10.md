Verdict: REJECT (narrow: the two blocking faults B-075 and B-086 are fixed; the wing loop GIF and the service sheet still fail, see findings 2 and 3)

# LOG-01a portal, fix rounds fx41 and fx43: art director review (ad16)

Reviewer: ad16. I drew none of this art. Build f09a8a6a (`G13_Dev/verify/game`); the three service files are byte-identical in `wt` and `verify` (md5 e49270a1..., a3681a6a..., f05da7a0...). Date 2026-12-17.
Bar: `docs/G13_SCOPE.md:113` (scope rule 4, MOTION12), AGENT_RULES "Art", the owner's approved art. Nothing here is owner approval.
All my frames and crops are in `RUN/tmp/ad16/` (`svc_NN.png`, `wing_NN.png` = every GIF frame extracted with PIL; scripts `ex.py`, `sheet.py`, `dz.py`, `track.py`).
The guard stopped me at call 55, so I did not reach item 4 (boring film) or item 5 (B-087). They are under NOT VERIFIED.

## Findings

1. **PASS. Service loop, full GIF: B-075 is fixed.** `docs/g13/contact/floors/floor_portal_service_loop.gif` (28 frames, 1760 x 920).
   - I read all 28 frames at 2x around the door, gantry and parking area (`s_0_1_2.png` to `s_26_27_11.png`). I read the door and ring frames at 5-7x with a changed-pixel overlay against empty frame 10 (`dz6.png`, `dz14.png`, `dz15.png`, `z_door_5_7.png`, `z_ring_7_9.png`).
   - Outbound, frame 6: the IFV stands in the opening on the passage floor. Its changed pixels stop exactly at the right-hand (near) jamb's vertical edge. Only the lintel cables cross its roof. Nothing is drawn over the jamb's rock cap: the cap block is untouched in the overlay.
   - Frame 7: the IFV is in the chamber, with the chamber pillar in front. Frame 8: it enters the bore, the ring's near edge is drawn over its nose, and the hull darkens toward the deep end. Frame 9: it has gone.
   - Inbound, frame 13: it comes out of the ring dark. Frame 14: it is in the chamber behind the wall. The blade's lower edge is cut cleanly by the wall top (the wall is nearer, which is correct), and the pillar is in front. Frame 15: it is in the opening again, clipped only by the near jamb edge and the lintel cables, and the gantry post is in front of the blade. No frame cuts the IFV in two or draws it across the wall top.
   - Turns step one 45-degree facing per frame: 2-3 NW, 4 N, 5 NE; 16-17 SW, 18 S, 19-20 SE, 21 E, 22 NE, 23 N, 24-27 NW. The parked frames (26, 27, 0, 1) are whole. The blade's top edge sits 1-2 px below the gantry soldier's boots in frame 0 (`dz0.png`). It is in front of him, not through him, so it is not a fault.

2. **MUST-FIX (minor, art). Wing loop GIF: the IFV is cut by the bottom edge of the picture in frames 20-23.** `docs/g13/contact/floors/floor_portal_service_wing_loop.gif` (28 frames, 760 x 520); crop `RUN/tmp/ad16/w_20_23.png`.
   - The wing GIF draws the same vehicle as the full loop, offset (780, 120). Per frame, the changed-pixel bboxes match and the counts agree within 1.5%, except frames 20-23. In those frames the full loop's IFV reaches y 652-666, but the wing picture ends at y 640. Counts: frame 20 shows 3724 of 4167 px, 21 shows 2670 of 4456 (about 40% missing), 22 shows 3260 of 4354, 23 shows 3987 of 4218.
   - What I saw: in 20 the wheel row is cut, in 21 the lower hull and tracks are gone, in 22 the lower half of the IFV is gone, and in 23 the rear is cut.
   - Required: the IFV is whole in every frame. Extend the wing crop down by about 30 px, or keep the loop's turn inside it.

3. **MUST-FIX (minor, art). Service sheet: two of the four "HOW IT RUNS" captions do not match their panels, and a third only half matches.** `docs/g13/contact/floors/floor_portal_service_sheet.png`; crops `RUN/tmp/ad16/sheet_how.png`, `sheet_zoom.png`.
   - Panel 2, "THROUGH THE BLAST DOORS AND INTO THE LINK": the panel has no vehicle in it. The passage, the chamber and the bore are all empty (I zoomed the bore at 2x), so it shows the moment after frame 9. Required: show frame 6, 7 or 8 (in the opening, or entering the ring).
   - Panel 1, "THE OUTBOUND LANE TURNS GREEN, THE APC PULLS OUT": it shows the parked APC. The only lane lamp in the panel is red, and the other lamp is cut off by the panel's top edge, so the green signal the caption names is not shown.
   - Panel 4, "IT LOOPS ROUND AND PARKS WHERE THE FIRST ONE STOOD": it shows the APC mid-turn facing north (frame 23), not parked. "Loops round" is shown; "parks" is not.
   - Panel 3, "THE INBOUND LANE TURNS GREEN, AN APC ARRIVES": correct. The IFV is in the opening and a green lamp shows.
   - Also, the sheet's subtitle still says "TWO LANES". Under A28 the mouth is one lane; if "two lanes" means the bore, it should say so.

4. **OWNER NOTE (design, not a fault). The centre line under single-file traffic.** Under A28 the vehicles run single file on the door axis, so they straddle the dashed yellow centre line in the passage (frames 6 and 15) and the dashed white centre line in the bore (frame 8). A painted centre line tells the viewer "two lanes, keep to your side", and here the one-lane traffic drives on top of it. That reads as wrong to me. It is the owner's call whether to replace it with edge lines or a single-lane marking (for example a solid line along each edge with arrows) or to keep it.

5. **PASS. West film, B-086 is fixed.** Frames `RUN/tmp/fx36/fx43west/` (enter 000-062, emerge 000-059).
   - I located the lift-lane frames by diffing against empty frames: enter 000-015 and emerge 022-043. I read all of them at 4-5x, following the vehicle (`RUN/tmp/ad16/t_enter.png`, `t_emerge.png`). I read emerge 026-029 at 9x (`t_em26.png`).
   - In every lane frame the IFV hull is solid olive with its blue stripe and turret. No yellow hatch stroke and no floor mottling crosses the hull top or sides. The floor shows only in the wheel gaps and through the sprite's own soft drop shadow, as in the approved sprite.
   - On the lane (enter 008-011 and emerge 030-034) the hull looks the same as off it (enter 000-001 and emerge 037-043). There is no wash.
   - Things drawn over the hull are all nearer standing props, correctly sorted: the stair handrail beam and its brown posts (enter 012-014, emerge 026-029), and the lift-call post with its yellow block (enter 003-008, emerge 035-038).
   - fx43's `fx43-match.png` and `fx43-match.log` agree, but they come from a separate probe film (`tmp/fx43/probe`), not this one, so I count my own reading as the evidence.
   - Observation, not a fault: the screen-space "LIFT · at surface" label covers most of the hull in enter 000-007 and emerge 038-043. It is UI, but it hides the vehicle at the lift. The owner may want it offset or faded under units.

6. **PASS (sheet scale). Lighting change.** `RUN/evidence/s1/fx43-lights.png` (zones n and w; before | after | changed pixels).
   - The changed pixels fall only on standing props: the lift pole, the gantry and lift-call yellow blocks and posts, the stair rail posts, the cones and the tripod lamp. The floor pools and the lit floor are unchanged.
   - After the change, the props keep their own shading and read as solid objects in the pool, no longer washed out. The floor pools still read as light on the floor. Nothing looks flat or wrong.
   - I judged this at the sheet's scale only (about 0.85x). No zoom: the guard stopped me.

ART DIRECTOR PASS - OWNER REVIEW PENDING: docs/g13/contact/floors/floor_portal_service_loop.gif
ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/evidence/s1/fx43-west.png (judged from its frames RUN/tmp/fx36/fx43west/)
ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/evidence/s1/fx43-lights.png

Not passed: `docs/g13/contact/floors/floor_portal_service_wing_loop.gif` (finding 2, B-089) and `docs/g13/contact/floors/floor_portal_service_sheet.png` (finding 3, B-090).

## NOT VERIFIED
- Item 4, `RUN/evidence/s1/fx43-boring.png` (B-077, B-078, B-079 recheck): not opened. The guard stopped me at call 55.
- Item 5, B-087 (the Leviathan's shadow over the gantry leg): not rechecked. ad15's description says it is cosmetic, but I did not look.
- `RUN/evidence/s1/fx43-west.png` itself (7464 x 13524): not opened. I judged the film from its source frames in `tmp/fx36/fx43west/`. I did not check that the sheet was built from exactly these frames.
- West film frames outside the lift lane (enter 016-062, emerge 000-021 and 044-059): seen only as 0.33x thumbnails (`th_enter.png`), not read at 2x.
- Lighting: not zoomed, and not checked with a unit standing inside a pool.
- fx43-match: not re-run on the fx43west film.
