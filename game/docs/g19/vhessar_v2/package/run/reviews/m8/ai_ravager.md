# ai_ravager: M8 independent review (r8a, two-key; I built none of it) - 2026-12-11

**Verdict: REJECT** (1 REJECT finding, F1. It is a builder fix by angle, not an owner decision. 6 notes.)

Inputs: concept `sheets/ai_ravager_m8_concept.png`, doc `$G/docs/g18/vhessar_v2/ai_ravager.md`, sprites built 11:21 from model
`tools/art/g18_vh2_ai_ravager.gd` (mtime 11:06:22, before the builder sweep at about 11:08 and the build), handoffs s10.md / s10b.md,
board seq 327/331/340/356/365.

## Re-run numbers (mine vs builder)
| Check | r8a (this review) | Builder s10b (evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY ai_ravager PASS checks=223` (reviews/m8/ai_ravager-verify.log) | PASS checks=223 (ai_ravager-verify.log) | yes |
| 3D sweep `scratch/s10b_sweep.gd`, run from $G | 480 cells, 0 fail cells, strut/legvis/bore/horn/scrhorn 0, leg_vis_min 0.21 (blade_sweep), 84 s (reviews/m8/ai_ravager-sweep.log, -sweep.json) | the same per-set lines, 77 s | yes: per-set lines identical apart from secs; JSON equal apart from secs/eye |
| eye `scratch/s10_eye.py` | 960 cells, 1 flag: blade_sweep 1x facing 0 frame 2, 65 px, share 0.56, at (148,95) (reviews/m8/ai_ravager-eye.log) | the same | yes |

Coverage gap (F6): `build()` returns tags `legs, hull, cand, bores` and no `head` (model line 62). The sweep runs horn and scrhorn
only `if tg.has("head")` (s10b_sweep.gd lines 171 and 199). So "horn 0 scrhorn 0" for this unit means **the check did not run**.
It does not mean the check passed. Horn reads were judged by eye only.

## Findings
1. **REJECT: horn read, blade_sweep, upward-mirrored elbow-spur pair.**
   - Where: `ai_ravager_blade_sweep.png`, frames 1-4 in facings 0-2. The clearest cells are facing 0 frames 1, 2 and 3 and facing 1 frame 1. The 1x sheet shows the same pair in facing 0 frame 4, facing 2 frame 1, facing 5 frame 6, facing 6 frame 5 and facing 7 frames 5-6.
   - What: two thin, tapered, parallel bronze prongs stand straight up at the top of the silhouette, above the body. In facing 0 frame 1 they sit beside the raised blade tip and make a "V" of two upward points over the hunched mass. At 1x this is the paired-upward-spike shape that the owner rejected before as horns.
   - Source: the two elbow spurs of the raised arm (`for k in 2`, model line 191). s10 mirrored them upward when the forearm is raised. With the fists carried at 3.0-3.2 m, the forearm stands near vertical, so the pair points straight up.
   - Why it is not approved: the approved sheet's BLADE SWEEP panel has the fists low and the spurs raking outward. The FRONT panel's spurs also rake outward at the elbows, never as a vertical pair above the top line.
   - Why the numbers missed it: see F6.
   - Fix by angle only: when the forearm is raised, rake the spurs outward and back along the upper arm, or fold them flat against the forearm. They must not point down (the s10 strut rule) and must not point within about 30 deg of vertical. Then re-run the sweep and look at the 1x cells again.
   - Crops: `reviews/m8/ai_ravager-blade_sweep-hornspur-cells-1x_x3.png` (r0 f1, r0 f2, r0 f3, r1 f1), `reviews/m8/ai_ravager-blade_sweep-r0f2-cell.png` (1x x4 and @2x x2), `reviews/m8/ai_ravager-blade_sweep-1x_x2.png`, `reviews/m8/ai_ravager-blade_sweep-2x_r0123.png`.
2. **Note (faithful): blade_sweep pose departs from the approved panel.**
   - The fists ride at 3.0-3.2 m (concept 1.5-1.7 m). The doc says so.
   - In facing 2 frame 5, facing 3 frames 3-4, facing 4 frame 2 and facing 5 frames 1-4, a single raised blade tip stands as one tall spike above the carapace, like a dorsal fin. It is not paired, it is the blade and it moves within 1-2 frames, so I do not call it a horn. It is the same cause as F1, though.
   - If F1 is fixed by lowering the sweep toward the concept height instead, re-check the s10 strut cells (blade_sweep frame 1 facing 4, frame 2 facing 3).
   - Crops: `reviews/m8/ai_ravager-blade_sweep-hornspur-cells-1x_x3.png` (r3 f3, r4 f2, r5 f2), `ai_ravager-blade_sweep-1x_x2.png`.
3. **Note (team colour): missile_artillery facing 1.**
   - Team-mask pixels per frame at 1x are 12, 2, 3, 3, 3, 3, 3, 3 in frames 0-7. Facing 0 has 25, 13, 10, ... and facing 2 has 24, 13, 10, ....
   - Cause: the pauldron tiers lift and the hatches open over the team plates.
   - The verifier checks only idle frame 0 and the move cycle, so it passes. For about 0.8 s in one facing the team read is close to nil.
   - Evidence: r8a mask count (this review, call 27). Sheet: `reviews/m8/ai_ravager-missile_artillery-1x_x2.png`.
4. **Note (defense): the move into the guard is a cut, then a small settle.**
   - Silhouette XOR between idle frame 0 and brace frame 0 is 803-1218 px per facing. Between brace frames 0 and 3 it is only 134-292 px.
   - So brace frame 0 is already the guard, and frames 0-3 are a small settle. It does hold (hold_last true).
   - Crop: `reviews/m8/ai_ravager-brace+disrupted-1x_x2.png` (left), `ai_ravager-fist_smash+brace-2x_r0123.png` (bottom).
5. **Note (death): it ends slumped and tilted on its legs, not lying flat.**
   - The body rolls about 30-40 deg and sinks, the glow goes fully dark by frame 3 and it holds.
   - This meets "lying or slumped still". In facings 4-6 the last frame looks close to the disrupted end pose. In death the lights are fully dark; in disrupted they are dim.
   - Crops: `reviews/m8/ai_ravager-death-1x_x2.png`, `ai_ravager-leap_slam+death-2x_r0123.png` (bottom).
6. **Note (evidence): the sweep horn and scrhorn checks are vacuous for this unit (no `head` tag), as explained above.**
   - A tag-only `head` range in `build()` would let the s10b screen-horn rule (seq 340) test the mechs too.
   - The builder's "horn 0 scrhorn 0" (board seq 356) should be read as NOT_EXECUTED.
7. **Note (palette): the bronze trim reads orange-brown at 1x.**
   - This is already a known weakness (b6/b8).
   - Strict orange count (R>150, G<120, B<70, R-G>60): 0 px, and red 0 px, on all 9 1x sheets.
   - The palette guard moved 2526 px (evidence/m8/ai_ravager-guard.log).
   - There is no Machine grey outside the team mask (verify PASS). The team plates are rendered grey (mask value 255) for in-game tint.

## Rulings on the flagged items
- **Eye flag, blade_sweep 1x facing 0 frame 2: ACCEPT as not a defect.** The 65 px blob at (148,95) is the venom-green sweep-light arc start: two crescent bands at the blade tip, beside the blade's lit rune slashes. It is a wedge or crescent, not a round lens, and it moves with the blade. Crop `reviews/m8/ai_ravager-blade_sweep-r0f2-cell.png`.
- **Upright mortar pods (missile_artillery): ACCEPT as not a defect. No eye or face read, no horn read.**
  - Frames 1-3: dark flat tops with bronze rims and yellow-green coil rings. They read as two banded launch tubes.
  - Frames 4-6: star muzzle flashes with shells climbing, so they read as firing.
  - Frame 7 (stowing): a 1-2 px lit port on each tube top (facing 1, and facing 3 with one tube). This is too small at 1x to read as eyes.
  - Not horns: the tubes are thick, flat-topped and banded, and sit on the back, not on the head.
  - They fire steeper than the approved 57 deg. That was ORCH-directed (seq 331) and the doc lists it.
  - Crops: `reviews/m8/ai_ravager-missile_artillery-2x_r0123_pods.png`, `ai_ravager-missile_artillery-1x_x2.png`.
- **K.FX-only screen-horn hits:** none could be reported, because scrhorn did not run (F6). By eye, the missile and mortar trails read as projectiles, not horns.

## What I looked for, and what I found
- **Strut / extra leg (all 9 sets, every frame, 8 facings, 1x):** No limb, blade or weapon off the ground lands on the feet line as a leg. The low blades in blade_sweep (facing 1 frame 6, facing 3 frame 4, facing 4 frames 2-3) sit at knee height inside the sweep arc and read as swinging blades. The sweep's worst reach is -1.9 px. Planted knuckle fists are supports by design.
- **Single eye:** The 8-lens cluster reads as a cluster of lit dots at 1x, never one lens. The fist charge glows always come as a pair (fist_smash frames 0-2, leap_slam frames 1-3; at @2x, fist_smash facing 3 frame 2 shows two balls). The mortar tops are covered above. Eye check: 1 flag, which is a false positive.
- **Horn:** see F1 (REJECT) and F2.
- **Mech legs:** short, armoured, digitigrade raptor legs with bronze actuators, pistons and claws. They are visible in every living frame (sweep minimum 0.21) and read as mech legs. They are slim next to the huge arms, but so are the concept's legs (a known weakness, not a defect).
- **Faithful:** silhouette, hunched spine, carapace, pauldron racks, back pods, fists, palette and team placement all match the sheet. Departures: F2 (sweep height) and the steeper mortar angle (ORCH seq 331).
- **Scary, not toy, at 1x:** a dark, hunched, armoured brute with spurs and glowing conduits. Not a round blob, but dark and muddy on a mid-grey ground.
- **Wind-ups:**
  - fist_smash frames 0-1: rears up, charged fists overhead.
  - leap_slam frame 0: coil.
  - missile_artillery frames 0-3: racks rise, shutters, pods stand.
  - blade_sweep frames 0-2: blades slide out, wound up to the right.
  - The impact rings are present.
- **Team colour:** present in all 8 facings in every set (23-57 px per frame), except F3.
- **Guns at @2x:** the ribbed missile racks with warheads and the banded mortar tubes with shells read as real weapons.
- **Doc truth:** the sets table matches the manifest (9 sets, frame counts, cell 220x190, pivot 110,150). The doc's sweep and eye numbers match my re-runs.

## Crops and logs (all in /home/claude/vh18/v2/reviews/m8/)
- Logs: ai_ravager-verify.log, ai_ravager-sweep.log, ai_ravager-sweep.json, ai_ravager-eye.log.
- 1x x2 sheets: ai_ravager-{idle,move,fist_smash,leap_slam,missile_artillery,blade_sweep,death}-1x_x2.png and ai_ravager-brace+disrupted-1x_x2.png. brace and disrupted share one image; every frame is shown.
- @2x sheets, facings 0-3: ai_ravager-blade_sweep-2x_r0123.png, ai_ravager-fist_smash+brace-2x_r0123.png, ai_ravager-leap_slam+death-2x_r0123.png, ai_ravager-missile_artillery-2x_r0123_pods.png.
- Cell crops: ai_ravager-blade_sweep-r0f2-cell.png, ai_ravager-blade_sweep-hornspur-cells-1x_x3.png.
- Tool: r8a_tile.py.
- Built but NOT read (budget): ai_ravager-blade_sweep-2x_r4567.png, ai_ravager-missile_artillery-2x_r0123.png (full-height), ai_ravager-leap_slam-2x_r0123.png, ai_ravager-death-2x_r0123.png. The last two are covered by the stacked leap_slam+death image.
