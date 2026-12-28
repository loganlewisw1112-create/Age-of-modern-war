# FLR-02-R dig and fit-out stages, Storage and Vehicle workshop: art director review 5 (ad33, Opus 5.5)

**Storage: REJECT.** **Vehicle workshop: REJECT.**
Both floors fail on the same blocking defect in the shared mucking kit (finding 1). B-148, B-149, B-150 and B-151 are fixed.
The guard nudged me at 70% of budget, so I stopped early. What I did not cover is listed at the end.

Frames: `RUN/evidence/s2/art5a-loops/frames/`. Crops: `RUN/tmp/ad33/` (`g.py` builds the grids, `mv.py` finds the moving regions).

## Checks re-run (one Godot, no renders)
- `ad33-parse.log` (Godot, `tmp/s2-art5a/parse.gd`): `PARSE ... OK` for all 4 generators (storage stage, storage floor stage, workshop stage, workshop floor stage).
- `ad33-seams-storage.log` (`tmp/s2-art3g/seams.py` on `tmp/s2-art5a/audit_storage.json`): `VIOLATIONS: 0`.
- `ad33-seams-workshop.log` (`tmp/s2-art4a/seams.py` on `audit_workshop.json`): `VIOLATIONS: 0`.
- `ad33-screen-storage.log` (`tmp/s2-art3m/screen.py`): `SCREEN OVERLAPS (duct x vehicle): 0`, gate part x duct `0   3D OVERLAPS: 0`, `DUCT ENDS UNCONNECTED: 0 of 4608 checked`.
- `ad33-screen-workshop.log`: the same, with `0 of 3072 checked`.
- `ad33-unchanged.log` (`tmp/s2-art5b/cmp.py unch`): `differing pixels: 0` for all four approved sheets (floor_storage, floor_storage_rooms, floor_workshop, floor_workshop_rooms).
  - This compares s2-art5a's renders (19:34-19:50) with docs. I was told not to render, so I did not make a fresh one. The renders postdate the last generator edits (18:41:45 and 18:44:40).
- All 5 python logs are byte-identical to the art5b logs (`diff -q`).

## Findings
1. **BLOCKING. Both floors. At the lift hopper, the tip cannot be seen: the load sinks inside a level skip and no rock is seen falling.**
   - **Where:** workshop dig_hall f120-f127 and f0-f4 (`wdh_tip3x.png`, 3x); storage dig1_hall f121-f127 and f0-f3 (`sd1_carry.png`, 2x). The same code drives storage dig2 and workshop dig_rooms.
   - **What I saw:** from f120 the skip sits square over the grizzly and hides it completely. From f125 to f1 the heap shrinks into the box while the skip stays still and level. No flap, falling rock, dust or grizzly shows at any point of the tip.
   - **Why it happens** (`g13_floor_storage_stage.gd`):
     - `_skip2` is 0.6 tile (2.4 m) square. The `_hopper` frame is only 0.56 tile wide, its mouth 0.44 tile, so the skip covers the hopper on screen.
     - The bottom flaps swing down only 0.22 m, under the skip body.
     - `_fall_rock(... z_hi 1.0, z_lo 0.9)` drops the 14 rocks from 1.0 m to 0.9 m. That is inside the hopper body, below its 1.15-1.28 m rim and grizzly, so every falling rock is hidden.
   - **Why it matters:** the owner wants working mechanisms shown, and this is the payoff of the whole muck loop. The load still vanishes. B-149 moved that from the carry to the tip; it did not end it.
   - **Fix:**
     - Make the hopper mouth wider than the skip, or stop the skip short of the mouth so the near half of the grizzly stays visible.
     - Drop the rocks from the skip's floor (z0+0.3) to the grizzly (1.28 m) and on into the dark mouth, where they can be seen below the skip's near edge.
     - Swing the flaps through about 60-90 degrees so they show below the skip, and add a small dust puff.
     - Or use a forward-tipping skip that rotates on the forks, which is the usual way a fork-mounted skip is emptied.
     - Then check f120-f4 at 3x on all four dig views.
2. **Minor (practice). Storage dig2_hall (the same timing as the workshop dig): the skip handler waits nose-in at the skip, with its operator in the cab, while the loader tips into that skip.**
   - **Where:** f56-f86 (`sd2_tip.png`, 2x). The bucket tips about 1 m from the handler at f64-f68.
   - **Why:** STAGES says the handler "sets it down and parks". In real practice the carrier stands clear of the loader's tipping zone. dig1 does this: the handler arcs away to park.
   - **Fix:** back the handler off at least 1 tile (in dig2 and the workshop dig) once it sets the skip down, as in dig1.
3. **Minor (art against text). Workshop fit_hall and fit_rooms: the forklift never sets its crate down or backs off.**
   - **Where:** f0-f63 (`wfh_fork.png` 2x, `wfh_fork2.png` 3x). The crate stays on the forks the whole loop.
   - **Why it happens:** `_fit_movers` lowers the forks from 0.6 to 0.05 m at f28-f31 and raises them at f35-f38, but `x` stays the same through f28-f38. So the truck never pulls out from under the crate.
   - **Why it matters:** STAGES says it "sets it down, backs off and lifts it again", and the loop should show that hand-over.
   - **Fix:** after the forks are down, reverse the truck about 1.5 m with the crate left on the floor (or on dunnage), then drive back in and lift. Or change the STAGES text.
4. **Minor (under-detailed, 3x only). Workshop fit_hall bay 1: the access tower at the reel bank housing rises on four plain white posts.**
   - **Where:** f16-f44 (`wfh_rig3x.png`). When raised, its deck and fitter are hidden behind the runway beam.
   - **Why:** it reads as stilts, not a real mobile tower (a braced frame with a ladder) or a scissor lift.
   - **Fix:** draw the scissor arms or the tower's braced frame, and keep the fitter visible.
   - I did not crop this at 5x.

## Bugs B-148 to B-151, checked
| Bug | Now | Seen in |
|---|---|---|
| B-148 banksman | FIXED. In storage dig2_hall f36-f50 he stands about 1.4 tiles south of the handler, still, never drawn over it. | `sd2_banks.png` 2.5x |
| B-149 skip load | FIXED during the carry. The load stays heaped above the rim: workshop dig_hall f116-f124 and storage dig1 f101-f124. It empties only at the hopper, but see finding 1. | `wdh_tip3x.png`, `sd1_carry.png`, `wdh_s8.png` |
| B-150 slings | FIXED. In fit_hall f0, f10, f50 and f56, dark legs with red shackles run from the spreader to the blocks. During the lift they are behind the runway beam. | `wfh_rig3x.png` 3x |
| B-151 crates | FIXED. The fitters hold a blue-grey crate in front at chest height: fit_hall walk_aisle_s and walk_aisle_w f0-f62. | `wfh_fork.png`, `wfh_fork2.png` 2-3x |

## Defect classes checked
| Class | Where | Seen |
|---|---|---|
| Things that vanish or are not shown | the tip at the hopper | **FAIL, finding 1** |
| Hopper mouth as rock falls | workshop dig_hall and storage dig1 every frame f116-f7 | The mouth is hidden and the rocks fall inside its body (finding 1) |
| Parts through each other | dig2 loader and skip f36-f41 and f86-f90; skip over the hopper | Only occlusion; seams 0 and 3D 0. PASS |
| Floating parts | rigging, skip, tower | Nothing floating. The reel bank housing hangs; its supports were not checked at 5x. |
| Hoists without ropes | fit load test | The rope falls and the slings are present. PASS |
| Walkers snapping | seams (at most 0.69 m a frame, 45 degree turns); fit_hall walkers every 2 frames | Smooth. PASS |
| Vehicle snapping | workshop dig strip8; handler and forklift every 2-4 frames | Smooth. PASS |
| Real practice | handler and loader; forklift; skip tip | Findings 1, 2 and 3 |
| Toy-like or under-detailed | the access tower | Finding 4 |
| Finished parts identical to the approved floors | unchanged log | 0 px on all 4 sheets. PASS (s2-art5a's render, not mine) |

## NOT COVERED (stopped on the guard nudge at about 70%)
- The wash bay, battery shop and electronics rooms (fit_rooms and dig_rooms): not cropped.
- The beam at the site cabin's west wall (workshop dig_hall): not cropped.
- Storage dig rooms (dig1 and dig2 rooms) and the storage fit views (unchanged since art3g; the fresh check shows 0 px).
- `storage_stages_sheet.png`, `workshop_stages_sheet.png`, `workshop_lessons_3x.png` and the GIFs against the PNG frames: not opened.
- Storage dig2 and workshop dig_rooms tip frames: judged from the shared code, not cropped.
- Research photos: not opened. Practice judgments rest on general knowledge.
- The game export: not run in game.
