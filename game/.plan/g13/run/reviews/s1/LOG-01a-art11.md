Verdict: REJECT (narrow: B-089 and B-090 are fixed and both sheets pass; the boring film still shows one flat, side-on Leviathan frame during the side step, finding 3 / B-096)

# LOG-01a portal, fix round fx44 (+ ad16's left list): art director review (ad17)

Reviewer: ad17. I drew none of this art. Build d87088bf (`G13_Dev/verify/game`). Date 2026-12-17.
Bar: `docs/G13_SCOPE.md` scope rule 4 (MOTION12), AGENT_RULES "Art", the owner's approved art. Nothing here is owner approval.
My frames, crops and scripts are in `RUN/tmp/ad17/` (`wing_NN.png` = every wing GIF frame extracted with PIL; `wing.py`, `wing2.py`, `wing3.py`).

md5 at d87088bf: `floor_portal_service_loop.gif` e49270a1b034dcc47f79fceee7b36403 and `floor_portal_service.png` 44cd465ffe0212ed67bd169fa983c735: unchanged since ad16 passed them. Sheet 3c766d69..., wing GIF f0e435cf....

## Findings

1. **PASS. B-089 is fixed. Wing loop GIF.** `docs/g13/contact/floors/floor_portal_service_wing_loop.gif` (28 frames, now 760 x 570).
   - I extracted all 28 frames (`RUN/tmp/ad17/wing_00.png` to `wing_27.png`) and compared each with the full loop cropped at offset (780, 120).
   - Every frame differs from the crop by the same 320 static px and no others: wall signs, the blue door panel, the chamber terminal and the gantry soldier, all palette-quantising differences. None of those pixels touches the vehicle in any frame (`wing3.py`; overlay `wing_mismatch.png`).
   - In every frame, all the vehicle pixels the full loop changes inside the wing's columns fall inside the wing picture. For example, frame 21 has 3814 of 3814 and frame 22 has 3626 of 3626 (`wing.py` output). The lowest point is full-loop y 666 against a picture bottom at 690.
   - By eye at 2x, frames 19-24 (`wing_19_24_2x.png`): the IFV is whole in 20, 21, 22 and 23, with its wheels, lower hull and blade all in the picture and about 25 px of floor below it at its lowest. Before/after `RUN/evidence/s1/fx44-service.png` agrees.

2. **PASS. B-090 is fixed. Service sheet.** `docs/g13/contact/floors/floor_portal_service_sheet.png` (1784 x 1897). I read the header at 3-4x (`sheet_sub3x.png`, `sheet_sub_end4x.png`) and the HOW IT RUNS strip at 2x (`how_12_2x.png`, `how_34_2x.png`).
   - Subtitle: "... LAUNCH RAILS AND FRAME REMOVED, ONE LANE THROUGH THE MOUTH, ENTRANCE LIGHTING ...". The source is `tools/art/g13_floor_portal_service.gd:12`.
   - The strip is drawn from render frames 6, 7, 19 and 31 (`g13_floor_portal_service.gd:18-21`). `signals()` (`g13_floor_portal.gd:626-629`) sets the outbound signal at x 9.0 green for PH 0.04-0.46 and the inbound signal at x 10.0 green for PH 0.50-0.92.
   - Panel 1: the upper-left lamp, outbound at x 9.0, is green and the other is red. The APC has left the parking spot and is under the gantry, nose to the door. Matches its caption.
   - Panel 2: the APC is in the door opening, its nose clipped cleanly by the near jamb, passing into the passage. Matches "through the blast doors and into the link".
   - Panel 3: the lower-right lamp, inbound at x 10.0, is green and the outbound lamp is red. The APC comes out of the opening blade-first. Matches its caption.
   - Panel 4: frame 31 is PH 0.969, and pose code `g13_floor_portal.gd:659-662` returns PARK, facing west, for PH 0.95 and above. The APC stands at the parking spot south of the gantry, facing NW, the same pose as the loop's parked frames. Matches "parks where the first one stood".
   - Cosmetic, not blocking: the subtitle runs to x 1779 of 1784, a 5 px right margin against 14 px on the left.

3. **MUST-FIX (minor, art). The boring film still has one flat, side-on Leviathan frame in the side step.** `RUN/evidence/s1/fx43-boring.png`, tile 4 (row 2, column 1 of the 4 x 6 grid); crops `RUN/tmp/ad17/bor_a.png`, `bor_t4_3x.png`.
   - In tiles 2, 3 and 5-9 the Leviathan faces NE into the eye: the drum is a round cylinder and the cutter ring faces the bore.
   - In tile 4, between 3 and 5 while it steps sideways onto the eye axis, the sprite switches for one frame to a side elevation facing screen-right. The drum reads as a flat box face with the blue panel and the yellow/black ring edge-on. Then in tile 5 it switches back to NE.
   - That is the B-079 symptom ("a flat, wrongly faced block for one frame"), still present at d87088bf.
   - Required: per B-079's fix, a machine working the eye turns only toward it. Keep the NE facing through the side step, or step one 45-degree facing per frame and back (MOTION12), never a one-frame pop.
   - Logged as B-096. I did not trace which yaw the view computed.

4. **PASS. B-077: the Leviathan is opaque and crisp.** `fx43-boring.png` tiles 2-9 at 1x and tile 4 at 3x. The hull, drum, tracks and backup deck are solid. No floor, lane paint or belt shows through, and nothing is doubled or ghosted. Static props and the machine have the same edge sharpness.

5. **PASS. B-078: the open door leaf is behind the drum.** `fx43-boring.png` tiles 2-9 (`bor_a.png`, `bor_b.png`). The grey west door leaf stays behind the Leviathan in every frame and is never drawn over the drum. In tiles 6-9 the machine sits centred on the door axis in front of the eye, with the drum in the ring.

6. **COSMETIC, confirmed. B-087: the shadow over the gantry leg.** `fx43-boring.png` tiles 4, 6 and 7. A small brown, translucent drop-shadow patch lies against the yellow gantry leg and post foot beside the belt. It hides nothing that matters: the machine, the belt and the leg all still read. Cosmetic, as logged; it stays DEFERRED. I did not trace it pixel-exact.

7. **PASS (props); units NOT VERIFIED. Lighting.** `RUN/evidence/s1/fx43-lights.png`, zone n AFTER, at 1x (`lights_after_mid.png`). The cones, rocks, barrier arches, gantry posts and tripod lamp in or near the floor pools keep their own top and side shading and read as solid objects, not flattened by the pool. No unit stands in a pool in this evidence, so I could not judge units.

ART DIRECTOR PASS - OWNER REVIEW PENDING: docs/g13/contact/floors/floor_portal_service_wing_loop.gif
ART DIRECTOR PASS - OWNER REVIEW PENDING: docs/g13/contact/floors/floor_portal_service_sheet.png
ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/evidence/s1/fx43-lights.png (props only)

Not passed: `RUN/evidence/s1/fx43-boring.png` (finding 3, B-096).
Still standing from ad16: `floor_portal_service_loop.gif` and `floor_portal_service.png` (md5 unchanged).

## NOT VERIFIED
- Item 4, the hi-def build change at d87088bf: no HD unit was rendered in verify or base, and no pixel compare was run. The byte-identical claim is unchecked by me; the guard's call budget ran out first.
- Units standing inside a light pool: not present in fx43-lights.png.
- Which yaw the view computed for tile 4 (finding 3): not traced.
- Owner note 4 from ad16 (centre lines under one-lane traffic) still stands for the owner.
