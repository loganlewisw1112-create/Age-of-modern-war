# FLR-02-R Vehicle workshop dig and fit-out stages: art director review 2 (ad32, Opus 5.5)

**Verdict: REJECT.** One blocking continuity defect in the dig mucking chain (finding 1), plus 2 minor findings. ad30's four
findings are all fixed. I stopped at about 60% of the call budget, as briefed; what I did not cover is listed at the end.

## Checks I ran again (logs in `RUN/evidence/s2/`, one Godot)
- `ad32-parse.log` (Godot, `tmp/s2-art4a/parse.gd`): `PARSE res://tools/art/g13_stage_workshop.gd OK`, `PARSE res://tools/art/g13_floor_workshop_stage.gd OK`.
- `ad32-seams.log` (`tmp/s2-art4a/seams.py` on `tmp/s2-art4e/audit.json`): `VIOLATIONS: 0`. It is identical to art4e-seams.log (diff empty).
  fit_hall now logs `walk_aisle_s` and `walk_aisle_w` at 0.69 m/frame against a 0.75 limit, turning at most 45.0 degrees.
- `ad32-screen.log` (`screen.py`): `SCREEN OVERLAPS (duct x vehicle): 0`; `static gate part x duct ... 0   3D OVERLAPS: 0`; `DUCT ENDS UNCONNECTED: 0 of 3072 checked`. It is identical to art4e-screen.log.
- `ad32-unchanged.log` (`tmp/s2-art4e/unch.py`): `floor_workshop_sheet.png ... differing pixels: 0`, `floor_workshop_rooms_sheet.png ... differing pixels: 0`.
  Those renders are from 18:18 and 18:23, after the last generator edits (17:48:57 and 17:52:23).
- Provenance: the art4e audit.json (18:14) postdates both edits. The fit frames (art4a, 17:07-17:14) predate the edits. Their `fit_hall` and
  `fit_rooms` sections in the art4a and art4e audits are equal (python dict compare). So the fit poses are unchanged. The fit pixels were
  not proved equal.

## Findings
1. **Blocking. dig_hall (and dig_rooms, same code), f85>f86 through f127 and f0 until the tip: the muck in the skip disappears when the
   handler picks the skip up, and the "full" skip goes to the hopper looking empty.** At 3x (`RUN/tmp/ad32/dh_skipfill.png`,
   `dh_skipfill2.png`), the skip shows its rock pile in f66-f85. At f86 the pile is gone, and the interior reads as an empty grey box at
   f88, f92, f100, f108, f116, f122 and f126 (`dh_carry.png`). The cause is in `g13_floor_storage_stage.gd::_handler`. While the skip is
   carried, `_skip2` gets `full` = 14 rocks. Its height formula puts those rocks at z0+0.4 to about 1.1 m, under the 1.6 m rim, so they
   are hidden. The landed skip gets `_landed()`, which is more rocks and stacks higher. The story of the loop is "loader fills the skip,
   handler carries it full to the lift", and this breaks it for a third of the loop. The code is the shared Storage kit, so the accepted
   Storage dig very likely has the same fault. I did not open the Storage frames. **Fix:** while carrying, draw the same rock count the
   landed skip had at f85, falling to zero over the hopper tip. Or heap the load to rim height, as `ST.muck_skip`'s `muck_pile` does
   (to 1.6 + 0.7 x fill). Then re-render the dig loops and check f84-f90 and f120-f127 at 3x.
2. **Minor. fit_hall and fit_rooms load test, f0-f30 (`RUN/tmp/ad32/fh_rig5x.png` at 5x): the test blocks have no rigging.** The yellow spreader
   sits flat on top of the blocks. From f16 the blocks rise with it, and no sling, shackle or lug joins them. The rope fall from the
   trolley to the hook is present. In a real proof-load test the weights are slung or shackled to lifting points under the spreader
   (A47, "no hoist without ropes"). **Fix:** draw 2-4 dark sling legs from the spreader ends down to lugs on the top block, about 0.4-0.6 m
   long, so the blocks hang below the spreader rather than touching it.
3. **Minor. fit_hall `walk_aisle_w/s` fitters, f8-f12 (`fh_walker6x.png` at 6x): the "carried crate" reads as an oversized tan head or
   hat.** It is a beige blob at head height with no arm or hand on it. At 1-2x (`fh_fork.png`) the fitter looks like a big-headed
   figure, not a man carrying a crate (STAGES: "two fitters carry crates along the aisles"). **Fix:** draw the crate as a distinct box held
   at chest height, with both forearms under it, in a crate colour, not skin or hat tan. Or put it on one shoulder with a hand on it.

## ad30's findings, checked
1. Banksman: **fixed.** In dig_hall f32-f72 (`dh_fast1.png`, `dh_fast2.png`, 2x) and f88-f100 (`dh_fast3.png`), he stands about 1.4 tiles
   south of the handler lane, static, never drawn over the handler or the loader. I saw this at 2x, not at my own 3x crop.
2. Shotcrete manipulator: **fixed.** In `art4e-crops-manip.png` (rooms f64, f72, f100, 3x), the boom is a solid member from a turret on
   the carrier, the nozzle head shows, and a grey plume with rebound reaches the face. I did not make my own rooms crop of it.
3. Dig provenance: **fixed.** `art4e-provenance.log` shows the renders started at 17:53:34, after the last edit. My own checks agree.
4. Fit-hall walkers logged: **fixed.** `walk_aisle_s` and `walk_aisle_w` appear in the fit_hall seams section.

## Defect classes checked, and what I saw
| Class | Where | Seen |
|---|---|---|
| Snapping or teleporting parts | dig_hall every 8th frame (`dh_strip8.png`), then every frame at f32-36, f92-98 and f80-90 (the largest frame-to-frame pixel changes: f33-35, f93-97) | The loader and handler move smoothly. **The skip load snaps away at f85>f86 (finding 1).** |
| Parts through each other | dig_hall gate f33-35 and f94-96 at 3x (`dh_gate3x.png`); loader over skip f58-f72 | The loader passes the raised boom post with the post drawn in front, consistent with the post being south of the lane, and seams finds 0. The bucket tips above the skip rim. PASS |
| Floating parts | fit load test 5x; dig props 3x | The test blocks hang from the spreader with no rigging (finding 2). Nothing else floating seen. |
| Hoists without ropes | fit load test f0-f30 | The rope fall runs from the trolley to the hook. PASS for the rope; rigging below the hook is missing (finding 2). |
| Snapping walkers | fit_hall fitters f6-f12, f47-f55 (2x, 6x); seams | Steps 0.69 m and turns at most 45 degrees, within the limits. Smooth. The carried crate is unreadable (finding 3). |
| Forklift crate cycle | fit_hall f0-f56 every 8th frame (`fh_strip8.png`) and f6-f12, f47-f55 at 2x (`fh_fork.png`) | The crate is held on the forks against the mast and the forklift tracks the blue lane marks with no spin. I did not see the pick-up or set-down frames, so it is not verified whether the crate is ever put down. |
| Small workshop props (dig hall) | dig_hall f0 at 3x (`dh_props3x.png`) | Viper with cutterhead and two crew, welding screen with a welder and a red bench, pallet racking with crates, site cabin, tyre stack. Detailed and grounded. A long brown beam meets the cabin's west wall; I did not check whether it ends at the wall or runs into it (not verified). |
| Toy-like or under-detailed | all crops | The loader is tall, with a tractor-style canopy, closer to a wheel loader than a low-profile underground LHD. This is the shared Storage kit, already accepted, so it is an observation for the owner, not a finding. |
| Finished parts identical to the approved floor | `ad32-unchanged.log` | 0 differing pixels on both approved sheets. PASS |
| Gate and duct (A50) | screen log | 0 overlaps, 0 unconnected ends. PASS |

## NOT COVERED (stopped at about 60% of the call budget)
- The wash bay, battery shop and electronics room at 3x. The fit_rooms and dig_rooms frames beyond the hall part.
- `workshop_stages_sheet.png` and `workshop_lessons_3x.png`: not opened.
- Research photos in `RUN/tmp/s2-art4b/ref` and `s2-art4e/ref`: not opened. So "matches real practice" rests on general knowledge for
  findings 2 and 3.
- The forklift's crate pick-up and set-down frames. The GIF pixels against the PNGs.
- The Storage dig frames, to confirm that finding 1 is there too.
