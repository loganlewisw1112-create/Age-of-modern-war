Verdict: REJECT

# LOG-01a portal, fix rounds fx28 and fx30: art director review (ad13)

Reviewer: ad13. I made none of this art. Tree judged: `G13_Dev/verify/game` at efc31ccf (read-only). Date 2026-12-16.
Bar: the owner-approved floors in `docs/g13/contact/floors` (approved sheets at d7f57115, extracted in `RUN/tmp/ad12/appr/`), A21, scope rule 4 and AGENT_RULES "Everything the text claims must be visible".
My crops are in `RUN/tmp/ad13/` (made with `t.py` there, nearest-neighbour zoom). The guard nudged me at call 51, so the NOT VERIFIED list at the end names what I did not open.
I checked that the verify tree's `build_fit_n.png`, `beacon_red_n.png`, `shots/blocked.png` and `floor_portal_loop.gif` are byte-identical to the wt tree's (cmp).

Four must-fixes. The fx28 fixes to ad12's findings are good. The new beacon is not where its text says. Three things a player sees in motion are wrong: an IFV disappears in the service loop, the Atlas's lit rear pops out of the bore, and the Leviathan is ghosted in the boring films.

## ad12's findings (art7)
| ad12 | Result | Evidence |
|---|---|---|
| 1 fit planks flat to screen (must-fix) | FIXED. Planks are now vertical in both views and read as on the wall. Same in game at 1x. | `evidence/s1/fx28-fit_plug_planks_n.png`, `_w.png`; `RUN/tmp/ad13/z_shots.png` (bottom panel) |
| 2 launch bore vague | FIXED. There is a muck floor strip with an edge inside the bore. | `evidence/s1/fx28-launch_bore_floor_n.png`; `RUN/tmp/ad13/z_cab.png` (right, back_launch_w at 8x) |
| 3 duct dead-ends | FIXED. A ribbed flexible vent bag now runs from the duct to the Leviathan's pipe, in the sprite and in game. | `evidence/s1/fx28-duct_vent_n.png`; `RUN/tmp/ad13/z_launch.png` |
| 4 mains drawn over the duct | FIXED. The duct now covers the mains. | `evidence/s1/fx28-mains_clear_of_duct_sheet.png` |
| 5 crown mesh starburst | FIXED. The starburst is gone. What is left is a hanging slab with two bent bars. It reads as broken concrete, not as sagging mesh, which is acceptable. | `evidence/s1/fx28-crown_mesh_rubble_n.png`; `RUN/tmp/ad13/z_shots.png` (middle) |
| 6 fan reads as a saw blade, toy colours | FIXED. The disc is dark with swept blades, the motor is desaturated, and the posts are thicker on base plates. | `evidence/s1/fx28-fan_blades_n.png`, `fx28-fan_stand_n.png` |
| 7 dig holes lost at 1x | FIXED. The hole field reads at 1x as a dark hatched patch inside the orange line. | `evidence/s1/fx28-dig_holes_1x_n.png`; `RUN/tmp/ad13/z_shots2.png` (top) |
| 8 B-061 red lamp, suggestion: beacon on the door header | NOT DONE as claimed: see finding 1. | `RUN/tmp/ad13/z_beacon.png` |
| 9 B-062 lamp glow on the tracks | JUDGED: acceptable lighting, not a defect (finding 6). | `evidence/s1/fx22-boring-zoom36.png`, `RUN/tmp/ad13/z_bor_a.png` (top) |

## Findings
1. **MUST-FIX. The new red beacon is not on the door header. It sits at the wall foot, partly behind the guard rail.**
   - Pictures: `docs/g13/portal/shots/blocked.png` and `blocked_unlit.png` (around x 505-525, y 150-172); also `shots/collapsed.png`. Crop: `RUN/tmp/ad13/z_beacon.png` (4x, lit above, unlit below); fx30's own `evidence/s1/fx30-beacon.png` (panels 3 and 4) shows the same.
   - What: `docs/g13/portal/SPRITES.md:129` and `handoff/fx30.json` say the housing is "bolted to the top of the door header (the gantry beam, 10.0 m)" with FOOT z 11.1. In game it is drawn at floor level on the hall wall face, under the vent grille, with the grey guard-rail beam crossing it. The header above the shut leaves (around y 95) is empty. The height in the FOOT box is not applied, or the sprite has no lift.
   - Why it matters: the text claims something the picture does not show (AGENT_RULES, art). It also misses the point of ad12's suggestion: a lamp low behind a rail is no easier to see than the old 2 x 4 px lamp.
   - Fix: draw it 10 m up on the header in both views, or correct SPRITES.md and the handoff to say where it really is. Retake blocked, blocked_unlit and collapsed.
2. **MUST-FIX. In the service loop the IFV drives through solid hall wall and nearly vanishes.**
   - Picture: `docs/g13/contact/floors/floor_portal_service_wing_loop.gif`, frames 7 and 18 (the same frames in `floor_portal_service_loop.gif`). Crops: `RUN/tmp/ad13/g_svc_wing.png` (all 28 frames), `RUN/tmp/ad13/z_svc_door.png` (frames 4-10 and 16-20 at 2x).
   - What: in frame 18 only a rear plate and two antennas of the returning IFV can be seen. The hull lies behind the wall panels to the right of the door opening, not in the opening. In frame 7 the outbound IFV is cut in two by the wall-top band. Frames 4 to 5 also turn the IFV about 90 degrees in one frame.
   - Why it matters: these loops are new since the approved sheet (the files did not exist at d7f57115). A vehicle that vanishes into a wall is the most visible fault in the set, and the owner will see it the first time the loop plays.
   - Fix: route the loop's path through the door opening, so the body is in the opening or clipped only by the jambs. Add in-between facings for the turn.
3. **MUST-FIX. The Atlas's lit rear floats in the black bore, then pops out.**
   - Picture: `RUN/evidence/s1/fx20-atlas-enter.png`, frames enter-052, 056 and 060. Crop: `RUN/tmp/ad13/z_atlas.png` (3x).
   - What: the cream liner drum stays almost fully lit inside the dark bore. At 056 its end hangs bright in the dark with no floor contact, and at 060 it is gone. This is the defect B-046 fixed for the Leviathan and the IFV (darken from the deep side, no lit body against black, no pop). The Atlas does not get that treatment.
   - Fix: apply the same depth darkening to the Atlas (and to every vehicle class that can enter a link), then re-film.
4. **MUST-FIX (until shown to be a capture artefact). The Leviathan is ghosted and doubled while it moves in the boring films.**
   - Picture: `RUN/evidence/s1/fx22-boring-a.png`, enter-003 and enter-006 (also soft in 000). Crop: `RUN/tmp/ad13/z_bor_a.png` (middle and bottom, 3x).
   - What: the moving Leviathan is semi-transparent and soft-edged. The floor, lane lines and belt show through its tracks and drum, and the chevron collar and bogies are doubled. The static props in the same frame are crisp, so either the view blends moving sprites or the film tool blends frames.
   - Why it matters: if the game draws it this way, the 400 t machine looks like a ghost every time it drives to the portal.
   - Fix: re-film on efc31ccf with a single-frame capture. If the ghosting is still there, draw moving vehicles opaque.
5. **Cosmetic. The skip at BAY 1 is a plain orange block.** `shots/launch.png` (around x 500-560, y 250-285), `RUN/tmp/ad13/z_skip.png`. It is in the owner-approved sheet, so I do not ask for a change. I note it only as the least detailed prop on the floor.
6. **B-062, the hall lamp glow on the Leviathan's tracks: acceptable lighting, cosmetic, not a defect.** In `fx22-boring-zoom36.png` and boring-a enter-000 the amber cone falls on the floor beside the machine and only touches the track edge. Light falling on a vehicle under a lamp is right. The owner would not read it as a fault.
7. **Cosmetic, no fault.** The launch loops (`floor_portal_loop.gif`, `floor_portal_wing_loop.gif`, 32 frames each, 140 ms) were checked frame by frame (`RUN/tmp/ad13/g_launch_wing.png`). The beacon turns over 8 frames and the belt moves. There is no pop at the wrap: frame 31 to 0 changes 978 px, like every other step. The Leviathan is static in this loop, as its drum sits in the bore.
8. **No fault.** In `fx18-lev1_emerge.png` the cutterhead comes out of the eye inside the ring at every sampled frame, the body is opaque, and the floor runs level into the bore. The w sprites `apron_launch_w` (hatched apron with its sort cut), `wall_near_n/w` (posts on plinths) and `back_launch_w` (bore with muck floor) are sound. `cab_alarm` (3 blink frames, 24 x 20) is tiny but correct.

## NOT VERIFIED (not opened; the guard nudged me at call 51)
- Films `fx18-ifv1_emerge.png`, `fx20-atlas-emerge.png`, `fx22-boring-b.png`, `-c.png`, `-d.png`. The fx22 and fx20 films were made before efc31ccf, and I did not re-film anything.
- `floor_portal_service_sheet.png` (the service contact sheet) at full size. I judged the service state from the service loop frames and `shots/service.png` only.
- `floor_portal_service_loop.gif` (full floor) frame by frame. I checked its per-frame difference counts only; they match the wing loop's.
- The w view in game: every shot and film is still n.
- Vertical metres, and whether the IFV in service-loop frame 8/17 passes through the booth's post (it is drawn behind the post; the geometry is unclear at 2x).
