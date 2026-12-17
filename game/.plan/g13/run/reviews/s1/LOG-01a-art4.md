Verdict: REJECT

# LOG-01a portal floor sprites, fourth submission: art director review (ad8)

Reviewer: ad8. I made none of this art and did not judge passes 1-3. Date 2026-12-16.
Bar: the approved drawing `docs/g13/contact/floors/floor_portal_sheet.png`, which is binding. This is an art director's verdict only. The owner has not approved these sprites.

## Summary
All four fixes from ad7 are met. The rubble now reads as a real cave-in at 1x, the dig face reads as fractured rock, the shell walls read as sprayed concrete, and the pipe elbows are whole. Nothing that had passed got worse: 78 of the 90 props are byte-identical to the start copy.
It still fails on one fault that no earlier review checked, and that a player sees every time a portal is built:
1. **The build stages do not line up with each other.** `build_dig` and `build_shell` draw a cavern whose back walls stand about one tile in front of the finished chamber's walls and end 46-49 px lower. `build_fit` is exactly the finished chamber. When a portal moves from shell to fit, the room jumps back and up, and the booth room and door housing appear from nowhere. The excavation is also smaller than the lining it is meant to hold, which is the wrong way round.
2. **(Smaller.)** At 1x, the half-barrel grooves on the dig walls read as a picket fence or railing on the rock, not as grooves.

## What I opened, in order (pictures before notes)
1. The approved sheet (full).
2. My own renders from `assets/art/g13_portal/props` (script `RUN/tmp/ad8/board.py`):
   - `RUN/tmp/ad8/stages_1x.png`: dig, shell and fit, n and w, at 1x.
   - `dig_3x.png`, `shell_3x.png`, `fit_3x.png` (fit at 2x).
   - `rubble_pipes_3x.png`: rubble, wall_pipes_0 and wall_pipes_4, n and w.
   - `approved_wing_3x.png`: the approved wing crop at 3x.
3. All eight `proof5/cutaway_*` panels, the window composite, and the approved window:
   - `RUN/tmp/ad8/cut_states.png`: collapsed n/w, blocked n, service w.
   - `collapsed_3x.png`.
   - `win_launch_cmp.png`: approved | composite | diff.
   - `elbow_4x.png` and `elbow2_4x.png`.
4. My own stage-in-scene test, written for this review:
   - `RUN/tmp/ad8/stages_in_scene_1x.png`: each stage pasted at the portal's anchor in `window_service_composite.png`. The anchor was found by matching `back_service_n`: 19 of 40 sample pixels exact at (1087,195), so the origin is (1296,316).
   - `dig_scene_3x.png`.
   - `stage_footprint_overlay.png`: each stage's outline over the finished `back_service_n` + `wall_far_n` + `wall_near_n`, at the same anchor.
5. Only after all of that: `reviews/s1/LOG-01a-art3.md`, the `fixcheck.md` Pass 4 section, `docs/g13/portal/SPRITES.md` and `manifest.json`.

## What each picture shows (written before reading the notes)
- **rubble n/w (3x and in collapsed n/w at 1x).** A heap of mixed angular stones with lit tops and dark gaps, front half included, with a ragged toe. There is no dark ring at the base. A torn mesh fan sticks up from the crown. It spills out of the eye in front of the ring, and the booth sits behind it. It reads as a cave-in at 1x. There is no contact shadow on the light floor (polish).
- **build_dig.** A grey-brown blasted rock chamber with a gravel floor and two muck heaps at the face. On the face there is a patch of dark dots: the drill holes. Thin vertical light lines run across both walls. At 1x my first note was "vertical lines = rock bolts? or mesh?": they read as a fence. The gravel floor is fine 1 px noise with more contrast than the hall's concrete.
- **build_shell.** Both sprayed walls carry one continuous lumpy grey relief, with no spots. The right part of the face is still raw rock behind white mesh. The orange rebar cage stands against the sprayed wall, with rebound chips at its foot. The formwork lies flat on the floor, and a black hose lies across the slab. The rock rim is still visible along the wall tops. It reads as shotcrete at 1x.
- **build_fit.** A clean kit render of the finished chamber: panelled walls, the door, the booth room, a bare seal ring around a black eye, the yellow gantry, rails and a pallet of segments. There are no lamps on the ring and no machine. On its own it is a plausible fit-out stage.
- **Stages in the scene (`stages_in_scene_1x.png`).** At the portal's anchor, the dig and shell caverns sit visibly lower and further forward than the chamber the fit stage shows. The finished walls that my paste leaves behind them stand about a tile behind and above their rock rims. The fit stage covers exactly the finished chamber.
- **Footprint overlay (`stage_footprint_overlay.png`).** The dig (orange) and shell (cyan) outlines run inside the finished walls along both back walls. The fit outline (magenta) traces the finished outline exactly. Screen bounding boxes, relative to the origin:

  | Sprite | Bounding box |
  |---|---|
  | dig | (-174,-72)-(167,161) |
  | shell | (-174,-75)-(172,162) |
  | fit | (-209,-121)-(241,178) |
  | back_service | (-209,-121)-(241,177) |

- **Texture beside the kit.** The painted rock is higher in contrast and larger in grain than the approved sheet's soft rock cap, and the gravel floor is finer and noisier than the hall floor. In a scene it reads as a different material (raw rock against finished concrete), not as a pasted-on photo. The rock and the kit walls take their light from the same upper-left side. The n and w versions are not mirror copies (my check: most mirror-identical pixels are empty ones). The rock pattern does not visibly tile at 1x.
- **Elbows (composite against reference).** The far elbow, collar and plate are whole in `cutaway_launch_n`. The near end stops behind the blue sign band, the same as the reference. In the w diff panel only 1 px edge lines remain at both ends.

## 1. The four fixes
| # | Fix (ad7) | Verdict | Picture |
|---|---|---|---|
| 1 | Rubble: broken rock over the near half too; no base outline; no bolt beside the booth; right-foot debris kept | MET | `RUN/tmp/ad8/rubble_pipes_3x.png`, `collapsed_3x.png`, `cut_states.png`. Proof report: collapsed n 1625, w 1991 (was 2461 / 2968) |
| 2 | build_dig: fractured grey-brown rock, visible drill holes, spoil on the floor | MET, with one new misread | `dig_3x.png`, `stages_1x.png`. The face is rock and the heaps sit on the floor. The drill-hole ring is a dotted patch at 1x and clear at 3x. The half-barrel lines read as a fence at 1x (fix 2 below) |
| 3 | build_shell: one continuous sprayed texture; formwork fixed or stacked | MET | `shell_3x.png`: both sprayed walls share one relief; the formwork is stacked flat on bearers |
| 4 | Pipe elbows whole inside `wall_pipes_0` and `_4` | MET | `elbow_4x.png` (launch n: reference and composite match), `elbow2_4x.png` (near end behind the sign band; w diff shows only 1 px lines) |

## 2. Does each sprite read as the real thing at 1x?
- **rubble:** yes. It is a cave-in heap, not a cone.
- **build_dig:** mostly. The rock, the muck and the drill holes read. The groove lines read as a railing (fix 2).
- **build_shell:** yes. It reads as shotcrete, mesh, a cage, formwork and a hose.
- **build_fit:** yes on its own, but not as the stage after the shell (fix 1).
- **wall_pipes_0/4:** yes. These are small mains ending in elbows into the wall.
- **Pasted on?** No. The painted rock sits beside the kit walls as a rougher material under the same light. The gravel floor's 1 px noise is the most "filter-like" part (polish).
- **Does the fitting stage fit between the shell stage and the finished portal?** Fit to finished: yes, it is the same chamber with the gear going in. Shell to fit: no. The chamber changes size and wall height between the two (fix 1).

## 3. Did anything that passed get worse?
My own script (`RUN/tmp/ad8/chk.py`) compared every prop against `RUN/tmp/art5/start`:
- Only 12 files changed, the n and w pair of each of these six:
  - `rubble` 157x141 -> 156x139
  - `build_dig` 345x237 -> 341x233
  - `build_shell` 345x237 -> 346x237
  - `sign` h 30 -> 31
  - `wall_pipes_0` 33x29 -> 29/30x25
  - `wall_pipes_4` 33x24 -> 23/24x18
- All the other 78 props, all 4 icons and `_preview_4x.png` are byte-identical.

The changed files are the fixes, so there is no regression. The window proof rose by about 130 px (launch 32703 -> 32834, service 16907 -> 17038), because the mains now end at the elbows. That is a documented deliberate difference. The game floor draws no red/green mains, which ad7 accepted. The approved sheet's mains and the white-and-red boxes on the east hall wall are also absent from the composite for the same reason (`win_launch_cmp.png`). They were not part of the portal sprites, so this is not a regression.

## 4. manifest.json and SPRITES.md
My script found no prop whose PNG size differs from `w*frames x h`, and no n/w pair that differs in class, key, frames or hz.
- These agree with SPRITES.md: the classes (aprons, backs and build stages are ground), rubble sorted at key 3.2, booth at 1.3, every frame count and rate (belt 16/12, fan 8/48, beacon 8/8, booth 32/7, cab 3/4, leaf 9/3, boom 8/4), and the footprints and door cells.
- `manifest.states` is now filled and matches the SPRITES.md table, including dig/shell/fit with an empty sorted list.
Small gaps (non-blocking):
- The SPRITES.md launch row does not list `wall_pipes_*`, but `manifest.states.launch` does.
- `hz` is an int on leaf (3) and boom (4) and a float everywhere else.
- The art5 fact `art.portal.sizes` matches the manifest's w, h and pivots for every changed sprite.

## Fix list (REJECT)
1. **Make the build stages one chamber** (`build_dig_{n,w}`, `build_shell_{n,w}`, checked against `build_fit_{n,w}` / `back_service_{n,w}`).
   - The dug cavern must be at least as large as the finished chamber, with its rock walls standing at or just outside the finished walls. The shotcrete shell must sit on that rock line, with the same back-wall corner and the same wall-top height as the fit stage, since the finished top edge is at y -121 from the origin. Today they sit at -72 / -75 and about one tile inside.
   - Either give dig and shell the booth recess and the door opening in rock, or show that space as unexcavated rock, so that nothing pops into existence at the fit stage.
   - Prove it with an outline overlay like `RUN/tmp/ad8/stage_footprint_overlay.png`, and with the three stages in sequence at the portal anchor in the hall scene, at 1x.
2. **Groove lines on the dig walls** (`build_dig_{n,w}`): at 1x they must not read as a fence. Make each half-barrel a short shadowed groove that breaks with the blocks, at varied lengths and spacing, darker on the shaded side and in the rock's own tones. No continuous light verticals at even spacing. Check at 1x in `stages_1x`.

## Polish (non-blocking)
- `rubble`: a soft contact shadow where the heap meets the light chamber floor.
- `build_dig` gravel floor: lower the 1 px noise contrast so it reads as a gravel bed, not static.
- The drill-hole ring is a dotted patch at 1x.
- The mesh fan on the rubble is straight lines.
- Carried over from ad5/ad7, still untouched: the `leaf_w` frame 0 -> 1 detail pop, and the 1 px cut-edge lines at the apron lip, belt, duct and booth triangle.
- Docs: add `wall_pipes_*` to the SPRITES.md launch row, and make `hz` a float on leaf and boom.

## NOT VERIFIED
- What the game draws over the hall's north-wall gap during the build stages. `manifest.states.dig/shell/fit` list no sorted props, so the `front_east_*` strips are absent. My in-scene paste sits over the finished composite and ignores sorting, so the near-left end of the cavern overlaps hall wall pixels that the game may not draw.
- The game's scaffold and pallet that SPRITES.md says go on top of the stages.
- The west elbows in their composite panel: I opened only the reference and the diff panel for w.
- Leaf, boom, beacon, belt and fan frames one by one.
- Any real in-game render with units on top.
