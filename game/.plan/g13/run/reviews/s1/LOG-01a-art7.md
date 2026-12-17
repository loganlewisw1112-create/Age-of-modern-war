Verdict: REJECT

# LOG-01a portal, enlarged ring (A21), fix round fx14-fx22: art director review (ad12)

Reviewer: ad12. I made none of this art. Tree judged: `G13_Dev/verify/game` at ca33433b. Date 2026-12-16.
Bar: the owner-approved sheets as they were approved (d7f57115, extracted to `RUN/tmp/ad12/appr/`), the house floors in `docs/g13/contact/floors`, A21, and ad11's must-fixes (LOG-01a-art6).
My crops are in `RUN/tmp/ad12/` (made with `t.py` there, nearest-neighbour zoom). The orchestrator stopped me at call 53 (budget guard), so the list at the end says what I did not open.

One must-fix stands. Everything else ad11 asked for is fixed or nearly fixed, and the ring, bore and service state now look like a real tunnel portal.

## Earlier must-fixes and cosmetics (ad11)
| Item | Result | Evidence |
|---|---|---|
| M1 see-through fade (B-045) | FIXED. IFV enter-036/037/038 at 5x: the body darkens toward black and stays opaque. No lining joint crosses the hull. Leviathan enter-100/102/104 at 3x: same. | `RUN/tmp/ad12/z_ifv_fade.png`, `z_lev_tail.png` (from `evidence/s1/fx18-ifv1_enter2.png`, `fx18-lev1_enter2.png`) |
| M2 Leviathan rear fully lit (B-046) | FIXED. In enter-098 to 104 the tail darkens from the deep side to the shallow side and is gone at 106. There is no lit body against black and no hard pop. | `fx18-lev1_enter2.png`, `z_lev_tail.png` |
| M3 no headwall above the crown in w (B-047) | FIXED. Both views now show about the same band of wall face above the thinner crown of the collar. | `RUN/tmp/ad12/z_crown.png` (back_launch n and w, 5x) |
| M4 floorless black disc, wrong ring recession (B-048) | FIXED for service: a lined bore with a floor strip receding up-right, joints shifted along the axis, the lane dashes carried in and a lamp inside. Vehicles drive on that floor in the films. PARTLY for launch: the raw-rock bore is black speckle with no readable floor plane (finding 2). | `z_eye_n.png`, `z_sh_service.png`, `fx18-ifv1_enter2.png` |
| M5 dig and shell do not foreshadow the ring (B-049) | FIXED. Dig has drill holes and a dashed orange break-out line centred on the eye. Shell has the rebar ring, a half-shuttered arch and props, 14 m across. Both views. | `z_stages_n.png`, `z_stages_w.png` |
| C1 lamps touch the ring | FIXED: no wall lamp sits on or next to the collar in either view. | `s_back_launch.png`, `s_back_service.png` |
| C2 fit shows an open void | FIXED in idea (a soft-eye plug), but the plug is drawn in the wrong projection (finding 1). | `z_stages_n.png`, `z_stages_w.png` |
| C3 collapsed crown | PARTLY. Mesh, a hanging slab and bolts are now there, but at game scale they read as a white starburst (finding 5). | `z_sh_blk.png` |
| C4 slab step at the mouth | FIXED as far as I could see: the service and launch slabs run level into the bore. I did not measure it. | `z_eye_n.png` |
| C5 leaf against heap | CONFIRMED correct in game: the shut leaf is drawn in front of the rubble. | `z_leafheap.png` (left) |
| B-043 fan blades | FIXED. An axial fan on a skid, with 8 blade phases that change 56-72 px of 396 per frame, so it reads as turning. The MODULE SLOT label no longer covers it in `shots/launch.png`. Its look is finding 6. | `z_fan.png`, `z_sh_launch.png` |

## Findings
1. **MUST-FIX. The soft-eye plank lines in fit are flat to the screen, not on the wall.**
   - Pictures: `assets/art/g13_portal/props/build_fit_n.png` and `build_fit_w.png` (around the eye, x 230-345, y 60-190 in n), and game shot `docs/g13/portal/shots/fit.png`. Crops: `RUN/tmp/ad12/z_stages_n.png` and `z_stages_w.png` (right panel), and `z_sh_stages.png` (bottom).
   - What: the plank joints are exactly horizontal screen rows in both views. On the n wall a level line on the face slopes at about 1:2 down to the right, like the coping, and on the w wall it slopes the other way. Drawn flat to the screen, the planks are tilted in world space and the panel looks pasted onto the screen like a venetian blind.
   - Why it matters: this is the same mistake ad11 rejected in M4, two projections in one hole. It is plain in the game shot at 1x.
   - Fix: draw the plank joints on the wall plane (slope +1/2 in n, -1/2 in w), or make them vertical, which stays vertical in both views. Keep the bolted flange.
2. **Cosmetic. The launch bore is vague.**
   - Picture: `props/back_launch_n.png` and `_w`. Crop: `z_eye_n.png` (left).
   - What: the raw-rock bore is black with brown speckle. Cutter scoring and the muck floor cannot be read at any zoom, and there is no floor edge, unlike service.
   - Why it is only cosmetic: in every frame I saw, the Leviathan's drum fills the eye in launch.
   - Fix: give it the same floor strip and edge as service, with a muck surface.
3. **Cosmetic. The new 1.6 m duct dead-ends in mid-air.**
   - Picture: `shots/launch.png` (around x 600-650, y 120-170). Crops: `z_ductend.png`, `z_sh_launch.png`.
   - What: the duct ends in a flat open cut about 4 m short of the Leviathan's own yellow vent pipe, and in line with it.
   - Why it is only cosmetic: the approved sheet's thin duct ended in the same place (`z_ductend_appr.png`). At 1.6 m, though, the gap now reads as a broken connection.
   - Fix: add a flexible vent-bag length to the machine's pipe, or an outlet hood on the duct.
4. **Cosmetic. The wall mains are drawn over the duct.**
   - Picture: `docs/g13/contact/floors/floor_portal_sheet.png` (around x 1220-1300, y 1610-1660). Crop: `z_duct_sheet.png`.
   - What: the green and red mains are drawn across the duct where it meets the hall wall, although the duct stands in front of the wall face.
5. **Cosmetic. The collapsed crown mesh reads as a white starburst at game scale.**
   - Picture: `shots/collapsed.png` (eye, around x 690-770, y 50-120). Crop: `z_sh_blk.png` (bottom).
   - Fix: darken the wires and cut their number, so they read as sagging mesh, not rays.
6. **Cosmetic. The fan blades read as a saw blade.**
   - Picture: `props/fan_blades_n.png`. Crop: `z_fan.png`.
   - What: they look like a light disc with radial slots rather than swept blades. The fan, duct and posts are also flat, saturated toy colours, and 1 px posts hold a 1.6 m duct. This is acceptable, but it is the weakest new prop.
7. **Cosmetic. The dig drill holes do not show in game.**
   - Picture: `shots/dig.png`. Crop: `z_sh_stages.png` (top).
   - What: only the orange dashed break-out line reads. The holes that show at 3x in the sprite are lost at 1x.
8. **B-061, the red alarm lamp. Judged cosmetic, not a defect of the blocked state.**
   - Picture: `shots/blocked.png` (around x 655-662, y 140-155). Crop: `z_leafheap.png` (right panel).
   - What: the lamp is about 2 x 4 px, sits behind the green and red mains, beside the shut leaf, and is lit one frame in three.
   - Why it is only cosmetic: the shut leaves, the red lane signals and the alert already say "blocked" clearly. The lamp adds nothing a player will notice.
   - Suggestion: in the blocked state, show the existing `beacon` prop with a red lens on the door header, where the hall can see it.
9. **B-062, the hall lamp glow on the Leviathan's tracks: NOT JUDGED.** I was stopped before opening `fx22-boring-*.png` and `fx22-boring-zoom36.png`. The next director must judge it.

## Also checked, no fault found
- Ring size and the eccentric collar: they agree in launch, service, blocked, collapsed and fit, in both views.
- Materials and lamps match the approved kit. The service ring lamps and jet fans are as approved.
- Vehicles are clipped by the ring's inner edge as they go up-right. No vehicle pixel lies on the collar in the frames I opened.

## NOT VERIFIED (not opened before the guard stopped me)
- The loops `floor_portal*_loop.gif` and `*_wing_loop.gif`, frame by frame. I judged only the launch contact sheet (approved and current), not the service sheet.
- These films: `fx18-lev1_emerge.png`, `fx18-ifv1_emerge.png`, `fx20-atlas-enter.png`, `fx20-atlas-emerge.png`, `fx22-boring-a..d.png`, `fx22-boring-zoom36.png` (so B-062), and the fx14 films. I saw `fx18-lev1_enter.png`, `fx18-lev1_enter2.png` and `fx18-ifv1_enter2.png`.
- The w view in game: every shot and film is n.
- The sprites `apron_launch_w`, `wall_near_n/w` and `cab_alarm` frames at zoom. `rubble`, `duct`, `fan_*` and `build_*` I saw.
- Vertical metres.
