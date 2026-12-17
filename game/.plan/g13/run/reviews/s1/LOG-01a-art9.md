Verdict: REJECT

# LOG-01a portal, fix rounds fx35 to fx38: art director review (ad15, continuing ad14)

Reviewer: ad15. I made none of this art. I continue ad14's review (the guard stopped it). I re-checked every ad14 conclusion myself from ad14's crops and from the source files. Date 2026-12-17.
Bar: scope rule 4 (`docs/G13_SCOPE.md:113`), AGENT_RULES "Art", the owner-approved hi-def sprites (ad14's extracts `RUN/tmp/ad14/atlas_ref.png`, `lev_ref.png`) and the approved floors.
My crops are in `RUN/tmp/ad15/` (nearest-neighbour zoom; script `ws.py` there for the west sheets). Nothing here is owner approval.

Two blocking faults remain: the service loop still drives the IFV through the wall (B-075, not fixed), and the IFV goes see-through in the lift approach of the west film (new, B-086). Everything else I was asked to check passes.

## Findings

1. **BLOCKING. Service loop: the returning IFV is cut by the right-hand door jamb's rock cap in frame 17; the outbound IFV drives over the same cap in frame 7. B-075 is still open.**
   - Pictures: `docs/g13/contact/floors/floor_portal_service_loop.gif` (30 frames, 1760 x 920, file dated 2026-12-16 22:17), frames 7 and 17. Crops: `RUN/tmp/ad15/svc_z.png` (frames 16-19 at 3x, area x 1130-1330, y 330-490), `RUN/tmp/ad15/svc_z2.png` (frames 4-9 at 2x), `RUN/tmp/ad15/svc_14_21.png` (1x); ad14's `RUN/tmp/ad14/svc_f17.png`, `svc_f17_18.png` show the same.
   - What I saw, frame 17: the hull lies mostly to the right of the door opening, on the jamb block. Its front third is drawn in the opening, in front of the jamb's face. Its middle is hidden under the jamb's granular rock cap with a hard vertical cut (about x 1263 in the gif). Only the rear plate, roof corner and the two antennas show above the cap, on the hall side. The vehicle reads as two pieces with a slab of rock through it.
   - Frame 7 (outbound): the reverse. The hull's rear end is drawn on top of the jamb's rock cap and face (about x 1230-1272, y 490-560 in the 2x crop), so the IFV appears to drive across the wall top.
   - Frame 8 (outbound, in the hall behind the lintel) and frame 18 (returning, clear of the wall, behind the yellow post) are correct. The turns (4-5-6, 19-20-21) step one 45-degree facing per frame; I agree with ad14 that they are acceptable.
   - Required: a vehicle passing a door is in the opening, clipped only by the near jamb and the lintel. Fix the loop path to run on the door axis (the B-081 eye-axis fix in fx38 did not reach this gif) and re-render both service loops.

2. **BLOCKING. West film: the IFV goes see-through in the lift approach. Floor stripes and floor texture show through the hull.**
   - Picture: `RUN/evidence/s1/fx36-west.png`; frames from `RUN/tmp/ad14/west/`. Crops: `RUN/tmp/ad15/west_z2.png` (4x: frames 097, 098, 101, 003), `RUN/tmp/ad15/west_z1.png` (frames 002-017), sheets `west_000.png`, `west_084_107.png`.
   - What: at 097 and 098 (emerge, side-facing, crossing the yellow-hatched lift lane) the yellow hatch stripes run across the hull top and the grey floor shows through the wheels. The hull is washed out and low in contrast. At 101 hatch strokes still cross the hull's upper edge. In the enter film, 000 to 003 and 010 to 012 show the same washed hull at the lift (003: floor mottling visible through the lower hull). Out of the lift area the same side sprite is solid and crisp (016-018), so the fault depends on location: either the hatched lift decal is drawn above the unit with partial alpha, or the unit is drawn with alpha there.
   - Required (brief and B-046/B-077 standard): the IFV stays solid in every frame. Draw floor decals under units. I did not check whether this predates G13 (see NOT VERIFIED). If it is G12 behaviour it still breaks the west film's "solid" check.

3. **PASS. West film ring entry and exit (enter 036-047, emerge 067-083).** Sheets `RUN/tmp/ad15/west_036.png`, `west_048_071_half.png`, `west_072.png`. The IFV is solid and darkens steadily from the deep side (042 to 046 nearly black, gone at 047), with no pop. The ring's near edge is always drawn over the hull. Nothing is drawn over the ring or the wall. Emerge starts as a dark shape at 067 and brightens to full by 074. The pillar is in front of the hull every time they overlap (029-034, 080-083). The cable tray and cables are in front of the IFV at the hall edge (024-028, 084-091), which is consistent. 048-066 show an empty bore with no stray pixels.

4. **PASS. Leaf sort and side frame, `RUN/evidence/s1/fx36-boring.png` (24 frames).** Crop `RUN/tmp/ad15/bor_0_11.png` (frames 00-11 at film scale), overview `RUN/tmp/ad15/bor_s.png`. In 02 to 07, while the Leviathan passes the open west leaf, the drum and cab are drawn over the grey leaf and the leaf never covers the drum (B-078 fixed in this film). Every frame shows the Leviathan in its three-quarter facing toward the eye. There is no flat side-on frame (B-079 fixed in this film). The body is opaque, with no ghosting (B-077).

5. **COSMETIC. Leviathan drop shadow over the gantry leg.** `fx36-boring.png` frames 06 and 07: the translucent shadow box extends past the tracks and lies over the yellow gantry's right leg, which looks washed (in `bor_0_11.png` around x 1780, y 640-700 and x 2430, y 610-690). Shadows belong on the floor, not on standing props. B-087.

6. **PASS. Atlas against the approved hi-def sprite.** `RUN/evidence/s1/fx35-atlas.png` (12 frames); side-by-side `RUN/tmp/ad15/atlas_cmp.png` (frame 042 at 3x beside `RUN/tmp/ad14/atlas_ref.png`); ad14's `atlas35_z.png`. It matches: a cream liner drum with a flat end cap, a timber-coloured rail on three brackets along the top, and the green cutter body ahead of the drum with the same panel in team blue (the reference shows it neutral grey, as it does for the Leviathan). It is the same design, not a stand-in. At game scale the drum's ring seams and bolt dots are softer than in the reference (only the long seams read). That is a cosmetic loss from scaling, not a design change. Depth darkening now works: the drum darkens from 050 to 066 and goes without a pop, so B-076's fault is not seen in this film. ad14's "ok-ish" is settled as a pass.

7. **PASS. Leviathan hi-def in the bunker view.** `RUN/tmp/ad14/b36_zoom.png` against `lev_ref.png`: drum rings, hazard-striped collar, rear deck with the yellow tank, black boxes, blue and copper pipes, frame posts and tracks all match. The panel stripe is team blue, as on the Atlas.

8. **PASS. Blocked-state beacon (B-074).** `RUN/tmp/ad14/beacon_shots.png` (blocked, unlit, collapsed). The red lamp now sits on top of the shut door leaves at the header, clear of the guard rail. It is lit with a glow in blocked and collapsed, and dark in unlit. It is readable at 1x. ad13's finding is resolved.

ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/evidence/s1/fx36-boring.png (leaf sort and facing; finding 5 is cosmetic)
ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/evidence/s1/fx35-atlas.png
ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/tmp/ad14/beacon_shots.png (docs/g13/portal/shots/blocked.png, blocked_unlit.png, collapsed.png)
ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/tmp/ad14/b36_zoom.png (Leviathan hi-def in the bunker view)

Not passed: `docs/g13/contact/floors/floor_portal_service_loop.gif` (finding 1), `RUN/evidence/s1/fx36-west.png` (finding 2).

## NOT VERIFIED
- `floor_portal_service_wing_loop.gif`: not opened. I assume it shares frames 7 and 17 with the full loop, as ad13 found.
- Whether the lift-lane see-through (finding 2) also happens on the east side or in G12 (`../../base/game`). I did not film either.
- West film frames 108-119: built (`RUN/tmp/ad15/west_108.png`) but not read. The change counts (fall from 2978 to 20 px by 119) show the IFV leaving the frame.
- The source film of ad14's `b36_zoom.png` (enter-001/006): I did not trace which evidence file it was cropped from.
- Beacon: judged from ad14's composite, not from the three shot files directly.
- fx36-boring frames 12-23 were checked only at 0.3x (static at the eye).
- Nothing was re-filmed on the current tree. fx36, fx37 and fx38 fixes are uncommitted per BUGS.md.
