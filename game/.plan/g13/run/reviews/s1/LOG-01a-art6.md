Verdict: REJECT

# LOG-01a portal, enlarged ring (A21): art director review (ad11)

Reviewer: ad11. I made none of this art. I take over from ad10, who ran out of budget before writing a verdict. I treated ad10's faults as unconfirmed leads and checked each one myself. Date 2026-12-16.
Bar: the approved sheets `docs/g13/contact/floors/floor_portal_sheet.png` (launch) and `floor_portal_service_sheet.png` (service), plus A21. The owner ordered the bigger ring but has not seen it.

## Version judged
- Sprites in `assets/art/g13_portal/props`, file times 09:01-09:03 local on 2026-12-16. md5 prefixes: back_launch_n c240f6a73ada, back_launch_w 1a67db5c755f, back_service_n 6a58365b6ded, build_dig_n 0a4a81b4830c, build_shell_n a051f98bb93f, build_fit_n 21865d7a0399, rubble_n 86f4f648c844. None changed while I worked.
- Films: frames in `RUN/tmp/fx10/{lev,ifv,atlas,launch}` (fx10 run) and the montages `RUN/evidence/s1/fx10-*.png`.
- Not judged, because fx12 is fixing them: the open leaf over the Leviathan's tail, the launch fan blades and stand, and the cab alarm lamp. The shots dig, shell, fit and collapsed in `docs/g13/portal/shots` are dated 22:29 on 2026-12-15 (old ring). I judged those stages from the sprites.

## What I opened (pictures in RUN/tmp/ad11/, made with t.py, or with ad10's f.py for films)
1. Both approved sheets, full size.
2. `stages_n.png`: dig, shell, fit, launch and service side by side at 1x. `eye_stages_n.png`: the eye area of the same five at 2x.
3. `z_launch_n.png` and `z_launch_w.png`: the ring at 4x. `lamps_n.png`: the two wall lamps beside the ring at 12x.
4. Pixel checks (script output quoted below): the column through the ring crown in n and w, and the bounding boxes of the ring and eye.
5. Films: `enter_z.png` (Leviathan enter 056-088, 2x), `enter_tail.png` (076-088, 4x), `launch_z.png` (launch 000/150/298, 3x), `atlas_z.png` (Atlas enter 024-044, 3x), `ifv_z.png` (IFV enter 014-023, 3x), `seethru.png` (IFV 021/022/023 and Leviathan 084/086/090, 7x). Montages fx10-lev-enter, -lev-emerge, -lev-launch, -atlas-enter and -ifv-enter.
6. `collapsed_comp.png`: back_service, apron_blocked, the shut leaves and rubble, placed on one origin by their manifest pivots, the way `portal_view13.gd:484` places them. I drew them in my own order, not by sort key (see item C5).

## Measured
- Ring and eye width: the ring colour (132,128,120) spans x 233-344 = **112 px = 14.0 m** (outer r 7 m). The eye is 89-90 px = 11.2 m, ad10's bbox x 243-332 (r 5.6 m). Both match fx7's posted EYE_R 5.6 m and headwall outer r 7 m. The eye is the same size and place in launch, service and fit in both views (ad10's bbox, consistent with my 4x views).
- Crown, n view (`back_launch_n`, column x 261): coping y 27-42, panel wall y 43-52, ring from y 53. That leaves **10 px of wall above the crown**.
- Crown, w view (`back_launch_w`, column x 175): coping y 35-50, a dark line at y 51, ring from y 53. That leaves **about 1-2 px**: the ring touches the coping.
- Vertical metres: NOT VERIFIED. The manifest says `wall_height 72` px. fx7's OPEN_RZ of 54.88 px for 5.6 m gives 9.8 px/m, which would put a 10.5 m ring top above a 72 px wall. Yet the sprite shows the ring under the coping. I could not reconcile these numbers, so I rely on fx7's model measurement for the 0.3 m clearance (`fact ring.size`, seq 1369). Horizontal widths I did verify.

## Answers to the brief
- **Materials, light, lamps and style:** they match the approved sheets. The ring is the same plain grey annulus with a dark inner seal band and radial ticks. The panel walls, coping, cream lamps, yellow gantry, rails, door and booth are unchanged. The ring of entrance lamps and the jet fan in service match the approved service close-up. Exceptions: the wall lamps now touch the ring (C1), and the crown in w (M3).
- **Is the ring built believably?** Partly. The invert is flat: the eye's bottom is a straight chord, and the lane line and slab run into the opening (z_launch_n, service). Both feet of the annulus stand on the floor in both views. But in w there is no headwall above the crown (M3).
- **Do the stages agree?** Fit, launch, service and collapsed agree on one ring. Dig and shell do not foreshadow it (M5).
- **Scale:** the widths are right (above). Vertical scale is NOT VERIFIED.
- **Passage, frame by frame:** no vehicle pixel crosses the annulus or the wall in any frame I checked. The launch drum sits still in the mouth for the whole bore. Emerge brightens with depth. But the faders are see-through (M1), the Leviathan's rear stays lit (M2), and vehicles hover in a floorless black disc (M4).

## MUST-FIX
1. **The fade-out is see-through.** In `seethru.png`, IFV enter-021 and -022 and Leviathan enter-084 and -086, the tunnel's dashed depth rings show through the vehicle's body. The vehicle is faded by alpha, not darkened. At 090 a faint ghost of the Leviathan's boom is still visible. Fix: keep the vehicle opaque and blend its colour toward the eye's black (about 12,12,14) by depth. Drop it only once it is fully dark, or draw the rings behind the vehicle.
2. **The Leviathan's rear stays fully lit inside the hole (the known limit).** In `enter_z.png` and `enter_tail.png`, frames 056-080, half the machine and then almost all of it is inside the eye. The visible rear is drawn at full brightness against black, with a hard mask edge. Darkening starts only at 080, and the machine is near black by 088. The IFV (019-023) and Atlas (040-043) darken as they cross, and the Leviathan's own emerge brightens with depth from frame 014. The headline vehicle therefore has the least believable entry, and it contradicts its own emerge. Fix: shade each part of the vehicle by its own depth behind the wall plane (a gradient along the tunnel axis, as the Atlas end cap shows in 041-042), not one value for the whole sprite.
3. **The w view has no headwall above the crown.** In `z_launch_w.png` (4x, around x 300-380, y 130-140), the ring crown is tangent to the coping. Column x 175 of `back_launch_w` has only 1-2 px of wall between coping and ring, against 10 px in n. The ring reads as cut into the top of the wall, with nothing above it to carry it, and n and w disagree. Fix: give both views the same headwall. Either add a crown band or upstand of concrete about 1 m (8-10 px) above the ring, or reduce the annulus from 1.4 m to about 0.8 m, so that n and w both show at least 8 px of wall above the crown. Apply the same fix to back_service_w and build_fit_w, which use the same ring.
4. **Vehicles hover in a floorless black disc, and the depth rings recede the wrong way.** In IFV enter-019 to -021 (`ifv_z.png`), the IFV rises about 15 px above the eye's floor chord as it goes deeper. That is right for parallel iso, but the eye has no floor behind the wall plane, so the IFV floats in black. The Atlas in 032-038 (`atlas_z.png`) hangs in the void with its shadow under it. The service depth rings shrink toward the bottom centre, while every vehicle moves up and to the right. That is two projections in one hole (ad10's lead, confirmed). The converging rings come from the approved service sheet, but no vehicle was shown inside the eye there. Fix: draw the tunnel invert as a floor strip that recedes up and right along the tunnel axis and darkens with depth, and shift the depth rings along the same axis instead of shrinking them downward. Vehicles then sit on a visible floor. Keep the approved ring and lamp look.
5. **Dig and shell do not foreshadow the new 14 m ring.** In `eye_stages_n.png`:
   - The dig drill round is a band of holes at about x 285-385, y 60-115 along the top of the wall, not centred on the eye (centre about x 288, y 122).
   - Shell has a flat rebar grid about 55 px wide at x 255-310 and no ring formwork.
   - In fit, a finished 112 px ring and black eye then appear from nothing.

   The w view is the same (`eye_stages_w.png`). That picture also shows the M3 crown touching the coping in build_fit_w and back_service_w.

   Fix: in dig, mark the eye: a drill round or break-out outline centred on the eye, 89 px wide. In shell, show the headwall ring's rebar or formwork annulus, 112 px wide, at the same place. Do both views.

## COSMETIC
1. **Wall lamps touch the bigger ring.** In `lamps_n.png`, the lamp at back_launch_n x 244-249, y 55-59 overlaps the annulus's top-left edge. The lamp at about x 334-340, y 100-106 is 1-2 px from the right edge. The same happens in w (`z_launch_w.png`, the lamps at the ring's left and top-right). The lamps stayed at their old spacing. Move them at least 4 px clear of the ring, or drop the two that are now on it.
2. **The eye in fit is an open black void, but nothing has been bored yet.** Show a plug, either a soft-eye panel or rock face, in fit. That also makes "launch" read as the moment the cutter breaks in.
3. **The collapsed heap fills the lower part of the eye only.** `collapsed_comp.png`: the heap covers the full width of the new eye and spills onto the floor, but the upper part of the 9.1 m opening stays a black void with a straight-line mesh fan (an old polish item). As a crown void above a muck pile this is believable. For polish, bend and sag the mesh lines and add hanging debris at the crown.
4. **A small step at the mouth (ad10's lead, partly confirmed).** In `z_launch_n.png` the raised launch slab, with a 2-3 px edge, runs into the eye, while the ring's right foot stands on the lower brown floor strip. The step is under 0.3 m. Polish only.
5. **Composite note, not a fault.** In my `collapsed_comp.png` the heap is drawn over the shut leaf, because I drew it last. In game, the leaf's sort key (8.0) is above the rubble's (3.2), so the leaf is drawn over the heap. I did not check this in a live collapsed shot.

## ad10's leads
| Lead | Result |
|---|---|
| No headwall or crown concrete above the ring | CONFIRMED in w (1-2 px), REFUTED in n (10 px, about 1 m). Now M3. |
| Two projections in one hole (service rings and vehicle placement) | CONFIRMED and raised to must-fix, because it makes vehicles float (M4). |
| Launch and fit eyes flat black, service has rings | CONFIRMED. Launch is fine, because the drum fills the eye. Fit is now C2. |
| Service lamp fixture with "antennae" | REFUTED. It is the jet fan on an angled bracket, drawn the same way as the approved service close-up (right of the ring). |
| Slab step at the mouth | CONFIRMED, minor (C4). |
| Vehicle pixels spilling over the right annulus at enter-060 | REFUTED. In enter-056 to -088, IFV 014-023 and Atlas 024-044, every vehicle is clipped at the eye's inner edge. No pixel lies on the annulus or the wall. |
| Depth arcs showing through the dimmed vehicle at enter-084 | CONFIRMED. Now M1. |
| Labels "LINK PORTAL" and "Boring n/30 tiles" over the wall top and ring | Still there in every film frame. Drawing code (ad9 item 1), not sprites; not part of this verdict. |
| Dig drill round high, not on the eye | CONFIRMED. Now M5. |

## Defects I looked for and did not find
- A vehicle drawn over the ring or wall, in all four films: none.
- A vehicle wider than the eye at the floor: hidden by the mask, so it cannot be seen in the films. I rely on fx7's geometry, which gives 0.32 m at the track corner (NOT VERIFIED by me).
- A pop at the end of a fade:
  - IFV 019-023 and Atlas 040-044 darken over 4 frames, with only a small last step.
  - The Leviathan darkens over 080-088, abruptly after its lit 056-080 (M2).
  - Emerge 014-032 brightens step by step.
- The launch drum moving or jittering: none. Frames 000, 150 and 298 are identical in place. The drum sits in the mouth with a dark crescent at the top left, which fits a cutter centre 1.1 m above the eye centre.
- Floating ring feet: none, in either view.
- A sloped or stepped invert: the chord is straight. Only the slab kerb (C4).
- Recycled or toy-like parts: none new. The ring and lamps are the approved kit, scaled up.
- Changes of colour or material against the approved sheets: none.
- Rubble too narrow for the new eye: no. It covers the full width.

## NOT VERIFIED
- Vertical metres of the back wall, and so the Leviathan's 8.7 m height against the eye in pixels (see Measured).
- Whether the w view of these films looks the same: the films show only n.
- Collapsed and blocked in game with the new ring (the shots are old; I made a sprite composite only).
- Emerge rim crops for 020, 038 and 050 at 5x (ad10's list). I judged emerge from the montage at 1x.
- The loops (`floor_portal*_loop.gif`) frame by frame.
