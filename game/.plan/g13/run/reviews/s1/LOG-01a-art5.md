Verdict: PASS

# LOG-01a portal floor sprites, fifth submission: art director review (ad9)

Reviewer: ad9. I made none of this art and did not judge passes 1-4. Date 2026-12-16.
Bar: the approved drawing `docs/g13/contact/floors/floor_portal_sheet.png`, which is binding. This is an art director's pass only. The owner has not approved these sprites.

## Summary
Both fixes from ad8 are met. Dig, shell and fit are now one chamber in both views. My overlay and all eight in-game states show it. The drill grooves read as short dark ticks in the rock, not as a fence. Nothing that had passed got worse: 89 of 96 files are byte-identical to `RUN/tmp/art6/start`. The 7 that changed are the six fixed PNGs and the manifest. The manifest matches the PNGs and SPRITES.md. I found no sprite fault a player would see that justifies a reject. The faults I did find are in the drawing code or sim, or are polish.

## What I opened, in order (pictures before notes)
1. The approved sheet (full).
2. My own renders, made with script `RUN/tmp/ad9/sheet.py`:
   - `RUN/tmp/ad9/stages_{n,w}_1x.png` and `_3x.png`: dig, shell and fit side by side.
   - `z3_build_dig_n.png` and `z3_build_shell_n.png`: back walls at 3x.
   - `rubble_{n,w}_3x.png`.
3. My own outline overlays:
   - `RUN/tmp/ad9/overlay_{n,w}_2x.png`: the dig outline (red) and shell outline (cyan) aligned by manifest pivot on build_fit.
   - `silhouette_diff_{n,w}.png`: fit-only pixels in red and dig-only pixels in blue.
4. Eight in-game shots from the real main scene, using driver `RUN/tmp/wp3c/run.sh`:
   - `RUN/evidence/s1/wp3b-ad9-{dig,shell,fit,launch,service,blocked,collapsed,severed}.png`, each 1600x900 with `portals 1`.
   - 2x crops: `RUN/tmp/ad9/game_a_2x.png` (dig, shell, fit, launch) and `game_b_2x.png` (service, blocked, collapsed, severed).
   - `RUN/tmp/ad9/launch_vs_approved_3x.png`: the approved wing beside the in-game launch.
   - The first attempt failed because of a parse error in `presentation/view/network_surface13.gd:246`, a file another agent is editing. I posted a warn to wp3d, the file parsed again, and I retook the shots. This was not a fault in the sprites.
5. Only after all of that: `reviews/s1/LOG-01a-art4.md`, the `fixcheck.md` Pass 5 section, `docs/g13/portal/SPRITES.md` and `manifest.json`.

## What I saw before reading the notes
- **build_dig.** A blasted rock box: fractured grey-brown blocks, a gravel floor and two spoil heaps at the face. On the face there is a cluster of small dark holes (the next round), and short dark ticks sit inside some blocks. At 1x the ticks are almost invisible. Nothing reads as railing, fence or stakes.
- **build_shell.** Sprayed lumpy concrete on the west wall and the left part of the face. The rock rim shows on the wall tops. The rest of the face is raw rock behind a white welded mesh. An orange rebar cage stands at the face with rebound chips below it, the formwork lies flat, and a hose crosses the slab. At 1x the white mesh is the strongest graphic on the sprite and reads as a grid laid over the rock (polish, below).
- **build_fit.** The finished chamber as a clean kit render: panel walls, door, booth room, a plain ring around a black eye, the yellow gantry, rails and segments. It is flatter and less weathered than the approved sheet, but it is unchanged since pass 1 and passed earlier reviews.
- **Overlay.** In n and w, the dig and shell outlines lie on top of each other and on fit's back-wall corners, top edge and side ends. The only mismatch is a low slab in front of the booth and door (camera-side front-left in n, front-right in w), which fit has and dig and shell do not:
  - n: 5,161 fit-only pixels and 29 dig-only pixels.
  - w: 4,958 fit-only pixels and 30 dig-only pixels.
  - This is the door sill and booth plinth, poured at fit-out. It is not the room jumping.
- **In game, in order (dig, shell, fit, launch, service).** One room: the same wall tops, back corner, side ends and front line in every state. The hall wall row to the right stops at the same place, and the left end meets the chamber at the same place. I saw no hall-wall pixels drawn over the chamber and no gap beside it. Rock becomes shotcrete, which becomes panel lining, in the same planes.
- **Approved launch beside the game launch.** Same chamber, door, booth, gantry, rails, ring and belt crossing to the hall. The Leviathan is the game's own unit sprite.

## 1. The two fixes
| # | Fix (ad8) | Verdict | Picture |
|---|---|---|---|
| 1 | One chamber through all stages, both views | MET | `overlay_n_2x.png` and `overlay_w_2x.png` (outlines on the finished walls); `game_a_2x.png` (dig, shell, fit and launch share one outline in the real game). Only the 1.1 m door-sill slab is added at fit (about 5k px, see above). Bounding boxes from the pivot equal fit's, as art6 measured (fixcheck Pass 5); my overlay confirms it in both views. |
| 2 | Grooves do not read as a fence at 1x | MET | `stages_n_1x.png` and `stages_w_1x.png`: no light verticals. `z3_build_dig_n.png`: short dark half-barrels inside single blocks, at uneven lengths. In game (`game_a_2x.png`, dig) they are not visible as lines at all. |

## 2. Played in order: one room being built?
Yes (`game_a_2x.png`, then `game_b_2x.png`):
- The wall tops, back corner and front line hold from dig to service.
- **Hall wall:** the in-game hall wall row ends at the same column in every stage. No overlap and no gap.
- **Floor edge:**
  - In dig and shell, the camera-side rock lip and the shotcrete lip stand where the low east wall will be.
  - In fit, a grey door-sill slab and the booth block appear in front-left (n). It reads as concrete poured at fit-out. For polish, a footing outline or formwork in shell would make it read as planned.
- **Door:** the 12 m opening is there from the dig on, and the leaves first appear in service, as SPRITES.md says.
- The game's own scaffold and pallet sit on top in shell and fit.

## 3. In the real game: each state against the approved drawing
The approved sheet shows only the launch state (plus its run panels). It is binding for the chamber, door, booth, gantry, ring, rails, belt and lining.

| State | Shot | Matches the drawing? | Differences a player would see | Fault in |
|---|---|---|---|---|
| dig | `wp3b-ad9-dig.png` | Pre-drawing stage; same chamber volume | None against the drawing. Label "DIGGING 70%" sits over the spoil heaps. | label: drawing code |
| shell | `wp3b-ad9-shell.png` | Same volume | The label says "FITTING OUT", the same as the fit stage. | drawing code (`portal_view13.gd:70` gives both stages the fitting label) |
| fit | `wp3b-ad9-fit.png` | Same chamber, door, booth, gantry and ring as the drawing, without gear | The ring is plain grey with no yellow and black seal blocks. That fits an unfinished stage. | none |
| launch | `wp3b-ad9-launch.png` | Yes: chamber, door, booth, gantry, rails, ring, belt and booms | (a) The "Boring 10/30 tiles / LINK PORTAL" label is drawn over the machine and the ring. (b) The chamber is drawn at about 0.78x the sheet's size, with soft, filtered edges at 3x (about 333 px against about 425 px across). That is the floor framing for the whole bunker view, not this prop. (c) The red and green mains run across the cut 1.1 m east wall in front of the booth; on the sheet they run on a full-height hall wall. This is unchanged since pass 4 and was accepted by ad7 and ad8. | (a) and (b) drawing code; (c) composition, pre-existing |
| service | `wp3b-ad9-service.png` | Yes; booms up, leaves open | The parked vehicle in the chamber is drawn see-through and dark-tinted over the open west leaf. | drawing code (unit draw in `under_floor_view.gd`), not the portal sprites |
| blocked | `wp3b-ad9-blocked.png` | Leaves shut, booms down, red lamps, alarm cab | The mains cross in front of the full-height shut leaf at about a third of its height. This follows the orchestrator's frame 1-8 leaf height decision and is pre-existing. The "LINK BLOCKED" label overlaps the ring. | composition (pre-existing); label in drawing code |
| collapsed | `wp3b-ad9-collapsed.png` | As blocked plus the heap | The rubble heap sorts in front of the parked Leviathan's nose, so it reads as rock spilled onto the cutter. That is believable, but it is decided by key 3.2 against the unit's key. The heap itself reads as a cave-in. | sort: drawing code, if a different look is wanted |
| severed | `wp3b-ad9-severed.png` | Shows the service look and "LINK PORTAL", not a sealed portal | In the sim, `links13._tick_severed` loses a severed link with no trip inside on the next tick (`_lose` sets `portal.link = -1`), so the portal goes back to having no link. The "LINK SEVERED" look exists only while a trip is inside. | sim design, not art; the severed-with-trip look is NOT VERIFIED |

## 4. Did anything that had passed get worse?
My own script, `RUN/tmp/ad9/regress.py`, compared against `RUN/tmp/art6/start`:
- Files: `identical 89 changed 7`.
- The changed files: `manifest.json`, `build_dig_{n,w}` (341x233 -> 450x298), `build_shell_n` (346x237 -> 451x299), `build_shell_w` (-> 450x298) and `rubble_{n,w}` (156x139 -> 174x144).
- In the manifest, only w, h and pivot changed on those six. No top-level key (states, footprints, icons, tile) changed.
- `build_fit` and every other prop are byte-identical, so nothing that had passed changed.
- In game, the collapsed and blocked states look as ad8 described, with the new soft contact shadow under the heap.

## 5. manifest.json and SPRITES.md
Also from `regress.py`:
- `size mismatches 0 props 90`: every PNG is `w*frames x h`.
- No n/w pair differs in class, key, frames, hz or state.
- `skip`, `wall_far` and `wall_near` exist for the launch list.
- `manifest.states` matches the SPRITES.md table, including dig, shell and fit with empty sorted lists and `wall_pipes_*` on the launch row.
- The stage text ("one chamber through the stages", the boxes from the pivot, "build_fit: unchanged since pass 1") matches what I measured.
- Neither file has a "severed" state. `portal_view13.gd:81` draws severed as blocked, which is consistent.
- One small gap: SPRITES.md does not say that severed is drawn as blocked (polish).

## 6. anim12_check --motion
I ran `godot --headless --path . -s tools/art/anim12_check.gd -- --group=g13_portal --motion`. It printed:

`ANIM12_CHECK group=g13_portal cannot read the manifest or its baseline` (after `Parse JSON failed` at `anim12_check.gd:43`)

The tool does not support this folder:
- It needs a baseline at `.plan/s12/base/g13_portal/`, which does not exist.
- Its `--motion` mode only checks `manifest.vehicles` with `anim61.motion12`. This manifest has props, not vehicles.

So the portal's motion (belt, fan, beacon, leaves, booms) is NOT VERIFIED by MOTION12. That is a gap in the tool, not a sprite fault.

## Fix list
None for the sprites.

## Drawing code faults (do not reject the sprites)
1. **Labels over the art** (`portal_view13.gd` info label and the floor view's label draw): "Boring 10/30 tiles", "LINK BLOCKED", "LINK COLLAPSED" and "DIGGING 70%" are drawn over the ring, the machine and the heaps. Place them above the chamber's wall top, at the pivot's y -121 or higher.
2. **Shell and fit share the label "FITTING OUT"** (`portal_view13.gd:70`). Give the shell look its own text, for example "SPRAYING LINING".
3. **The parked vehicle in service is drawn see-through and dark-tinted over the open leaf** (unit draw in `under_floor_view.gd`). Draw it opaque, or sort it behind the leaf.
4. **Rubble sorts over the parked Leviathan's nose** (key 3.2). This is acceptable as spill; if not wanted, sort the rubble behind any unit standing on the eye cells.
5. **Floor framing scales the floor to about 0.78x, with filtered edges.** This covers the whole bunker view and is pre-existing. Pixel detail is softened in game compared with the 1x sprites. I list it for the orchestrator and did not judge it here.

## Polish (sprites, non-blocking)
- `build_shell`: the white mesh over the raw face is the brightest graphic on the sprite and reads as a grid at 1x. Drop it toward the rock's shadow grey and break the lines where the mesh laps and sags.
- `build_shell`: show the door-sill and booth-plinth footing (formwork outline or rebar) so the slab that appears at fit is foreshadowed.
- `build_fit`: still flat and clean beside the approved sheet's weathered panels. It has had no change since pass 1.
- Still open from earlier reviews: the `leaf_w` frame 0 -> 1 pop, the 1 px cut-edge lines, and the straight lines of the mesh fan on the rubble.
- SPRITES.md: add one line that says severed is drawn as blocked.

## NOT VERIFIED
- The w stages in game. The driver and the practice map show only the n portal. I checked w in my own overlays only.
- The severed look while a trip is inside the link.
- Motion frames one by one (belt, fan, beacon, leaf, boom), and MOTION12, because the tool does not support this folder.
- Units walking over the build stages.
- I took one still per state and did not play the stage changes in motion.
