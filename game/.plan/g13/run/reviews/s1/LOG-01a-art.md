# LOG-01a tunnel portal game sprites: art director review (ad2)

Reviewer: ad2 (independent; made none of this art). Date 2026-12-15. Cut short by the budget guard at 27 of 36 calls:
parts not reached are marked NOT JUDGED.

## Verdicts
- **A. Faithful to the approved sheet: REJECT.** The cut changes the door jamb, the booth and adds dark seam lines.
- **B. New parts: REJECT.** Pass: boom raise, lane lamps, build_fit. Fail: rubble, build_dig, build_shell, door leaves, cab alarm, all four icons, beacon timing.
- Nothing in B has been seen or approved by the owner.

## Evidence opened
- `RUN/evidence/s1/portal/window_launch_side.png`, `window_launch_diff.png`, `cutaway_launch_n.png`, `cutaway_launch_w.png`,
  `cutaway_service_n.png`, `cutaway_collapsed_n.png`, plus `window_report.txt`, `cutaway_report.txt` and `motion_check.txt`.
- My 3x crops: `RUN/tmp/ad2/crop_launch_n.png`, `crop_launch_w.png` (left half = full render, right half = sprite composite).
- My nearest-neighbour enlargements in `RUN/tmp/ad2/`: `icons_4x.png` (4 new icons + 6 `g12_catalog/icons`), `rubble_4x.png`,
  `leaf_w_2x.png`, `leaf_e_2x.png` (all 9 frames), `boom_a_3x.png` (all 8 frames), `cab_sig_6x.png`, `build_2x.png`.
- Pixel compare (PIL): `cab_alarm_n` vs `cab_ok_n`: **0 differing px, 0 red px** (`w` version also 0 and 0).
- Parity lines from the artist's report: `PARITY launch: kit build vs approved png: differing=0` (and the same for service). So the
  left panels are the approved drawing.

## A. Faithful to the approved sheet
| Row | Result | Visible evidence |
|---|---|---|
| Removed items drawn by the game (Leviathan, APCs) | NOT VERIFIED | The diff shows the Leviathan and APC removed as declared. I did not see a game render with the unit sprites in place. |
| Removed figures | NOT VERIFIED | Same as above. Only the booth operators remain. |
| Removed hall wall pipes | FAIL (missing) | `window_launch_diff.png`: long red runs along both hall walls. SPRITES.md says nobody draws them now, so the pipes are simply missing, not handed to the game. |
| Colours, wall, eye ring, gantry, belt, apron (launch n/w, service n) | PASS | Crops match the approved render apart from the rows below. |
| Door leaf + jamb, launch n | FAIL | `crop_launch_n.png`: the approved drawing has a dark jamb post left of the leaf. In the composite the post is gone and a lighter leaf side face shows instead. |
| Door leaf + jamb, launch w | FAIL | `crop_launch_w.png`: the same fault on the right side of the leaf. |
| Booth (layer order), n and w | FAIL | Composite: a dark slab sticks out under or past the glass booth like a floating table top. It is not in the approved drawing (both crops). |
| Dark seam lines from the cut | FAIL | Composites show 1 px dark outlines around `wall_far`, the leaf, the skip and the belt. There is also a long dark diagonal line across the hall floor: n from the left wall to the front lip, w from the front lip toward the right wall. None of these are in the approved drawing. The diff images show them as outlines. |
| Cut-off piece on `wall_far`, w | FAIL | `crop_launch_w.png`: a small dark spike on top of the grey cabinet left of the leaf (about x 1780-1795 in the crop). |
| Wall cable | Minor | The yellow wall cable turns into a black-and-yellow hatched line in the composite; the approved one is a plain yellow dotted line. |
| Light direction, west version | PASS | Lit faces in `cutaway_launch_w` match the approved render. One kit light. |
| Service n | FAIL | Same jamb, booth slab and floor seam faults (`cutaway_service_n.png`). |
| Service w, blocked w, collapsed w | NOT JUDGED | Out of budget. |

## B. New parts
Standard: scope rule 4 (docs/G13_SCOPE.md:113).

| Part | Result | Evidence and reason |
|---|---|---|
| rubble | **FAIL** | `rubble_4x.png`: I confirm the orchestrator's impression. It is a dome of axis-aligned cubes, all at the same iso angle and in a few flat tones. It has no angular broken rock, no fines skirt sloping out at the angle of repose, and no broken lining (concrete segments, bent ribs, mesh) even though it comes from a lined link. It reads as voxel crates. The same cube pile is reused as spoil in `build_dig`. |
| build_dig | **FAIL** | `build_2x.png`: it shows the finished hall (finished wall panels, wall lamps, yellow floor lines) plus a small cube heap. A dig stage should show a raw rock face, rough floor and spoil. As drawn it is the finished art minus parts, so the mechanism is not shown. |
| build_shell | **FAIL** | Finished lit walls with the eye ring and two posts. There is no formwork, rebar or shotcrete stage. It is a subset of the approved art, not a build stage. |
| build_fit | PASS | Reads as nearly finished fit-out (gantry, leaf and booth in place). Acceptable as the last stage. |
| leaf_w (9) | **FAIL** | Frame 0 is the approved 10 m leaf. Frames 1-8 are 7 m tall, so the leaf drops about 30% in height in one step; SPRITES.md admits this. The leaves are plain slabs: no hinge, gasket, stiffeners or actuator, so the mechanism is not visible. |
| leaf_e (9) | **FAIL** | `leaf_e_2x.png`: frames 0-3 are a short block that grows taller each frame. A leaf on a vertical hinge keeps a constant top height, so this reads as a leaf rising out of the floor. Same plain slab as leaf_w. |
| boom_a / boom_b (8) | PASS | `boom_a_3x.png`: smooth 0-to-90 degree swing about the post with correct iso foreshortening, in the approved boom style. A counterweight tail would help but is not required. |
| cab_alarm (3) | **FAIL** | Pixel-identical to `cab_ok` (0 px differ, 0 red px). There is no alarm state at all. |
| cab_ok (3) | PASS | Green screen with blinking dots. |
| lane lamps sig_* | PASS | `cab_sig_6x.png`: clear red and green lens. They match the approved red lamps. |
| icon connect_bunkers | **FAIL** | `icons_4x.png`: two flat grey boxes and an orange bracket. It is vague and does not show a link. It is far below the shaded catalog icons beside it (a_falcon, a_packhorse, ...). |
| icon line_link | **FAIL** | A grey bar between two yellow posts. It reads as a fence or barrier, not a lined bore. Flat. |
| icon send_vehicle | **FAIL** | A flat cartoon tank with a green arrow. It looks toy-like, the vehicle is not one the portal sends (Leviathan or APC), and the detail density is below the catalog icons. |
| icon portal | **FAIL** (closest) | A grey frame, a black hole and two lamps. It reads as a gate, but it is flat and unshaded and does not match the approved portal's round eye. |
| beacon (8 steps) | **FAIL** (minor) | `motion_check.txt`: `beacon_n n= 8 zero_steps=2` and the same for `_w`. A one-turn beacon that repeats two frames stutters. |
| booth_service (24 of 32 still) | Not a fault | This is the approved operator loop (idle holds). Parity is 0 px for the approved build. I did not check that the cut sheet matches the approved loop frame by frame (NOT VERIFIED). |
| booth_launch (10 of 32 still), cab (1 of 3) | Not a fault | Approved loop; a blink lamp holds on purpose. |
| belt, fan_blades, boom, leaf | No still steps | Per `motion_check.txt`. |

## Motion tool
I ran `tools/art/anim12_check.gd -- --group=g13_portal --motion` and it printed
`ANIM12_CHECK group=g13_portal cannot read the manifest or its baseline`. It needs a baseline at `.plan/s12/base/<group>/`. Its
motion12 check also judges only `units` with `anim61.motion12` kinds, not props, so it cannot judge this group. Output:
`RUN/tmp/ad2/motion_run.txt`.

## Rubble references
- Downloaded, not opened (the budget guard stopped new looks):
  - `RUN/tmp/ad2/ref/uttarakhand.jpg` from https://commons.wikimedia.org/wiki/File:2023_Uttarakhand_tunnel_collapse.jpg
  - `RUN/tmp/ad2/ref/angeles_rockfall.jpg` from https://commons.wikimedia.org/wiki/File:Minor_rockfall_on_Angeles_Crest_Highway_2014-11-05.jpg
- The rubble verdict rests on the sprite itself (cubes, one orientation, no fines, no lining) and does not depend on the photos.
  The artist's redo must open real photos and list them in the item's RESEARCH.md.

## Fix list
1. Restore the door jamb post next to the leaf in `leaf_w_*`/`wall_*` (n left of the leaf, w right of it), matching the approved drawing.
2. Fix the booth layering: remove or correctly occlude the dark slab under `booth_launch`/`booth_service` (n and w).
3. Remove the 1 px dark seam outlines the cut adds around layers, and the long dark diagonal line across the hall floor (apron and back edge). Re-run the proof until the diff shows no outlines.
4. Remove the stray spike on top of `wall_far_w`.
5. Decide who draws the hall wall pipes: bake them, or name the game system that draws them. Today they are missing.
6. Match the wall cable to the approved plain yellow line, not a hatched line.
7. Redraw `rubble` from real collapse photos: angular broken rock in many sizes and rotations, a fines skirt at the angle of repose, broken lining segments, bent rib or mesh. No cubes.
8. Redraw `build_dig` and `build_shell` as real stages: raw rock face, rough floor and spoil without finished panels or lamps for dig; formwork, rebar or shotcrete and partial lining for shell. Do not reuse the rubble pile.
9. Keep the door leaf height constant through every frame: leaf_e must not grow out of the floor, and leaf_w must not drop from 10 m to 7 m in one step (scale the change over the frames or fix the open frame). Add a visible hinge or frame and an actuator so the mechanism reads.
10. Make `cab_alarm` a real alarm: red screen or flashing red lamp, different from `cab_ok`.
11. Redraw the four icons at catalog density (shaded, lit, one clear subject): connect_bunkers = two bunker hatches joined by a bore; line_link = a lined tunnel section; send_vehicle = the real Leviathan or APC entering an eye; portal = the approved round eye with gantry.
12. Give `beacon` 8 distinct steps (no repeated frames).
13. Successor: judge service w, blocked w and collapsed w, and open the two downloaded photos.
