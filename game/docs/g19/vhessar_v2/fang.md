# Fang (Vhessar v2, infantry)

Ritual-soldier caste line warrior for boarding and Duels, 2.68 m (shot list size_m). Owner-approved concept sheet
`docs/g19/vhessar_v2/sheets/fang_v2_concept.png` (all v2 sheets approved 2026-12-10 15:59). Traces to: Q1 A apex
predator (cobra hood, forked tongue, slit acid pupils, long fangs), Q2 A line soldier (2.68 m stooped, reared taller
in the hood flare), Q4 war-harness for the Ritual-soldier caste (crossed straps, bronze studs, plated belt, team
war-kilt, torc, bronze lamellar left pauldron, bone vambraces, trophy skulls), Q7 A palette, Q8 A hunt (tongue tastes
prey; the hood flares before every strike so enemy infantry flinch), Q9 A biped with a heavy banded tail, Q10 A wide
war-hood with the cobra eye-mark and NO horns, Q11 A + C (bites; serpent-forged fang-glaive with a venom channel). The
v1 slot and set ids are kept (board leap signature). The model is the approved one (built by ORCH); M4 added only
pose keys, effects and the sets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing (body bob), the hood breathes (half-folded 0.2..0.4), forked tongue flicks out and in, head turns, tail sways, the left claw and glaive shift |
| walk | move | 8 | 10 | yes | stalking walk on the gait phase (ph = j/8, stride 0.95 m), bob, left arm swinging opposite the legs, glaive carried upright, tail swaying, tongue tasting |
| glaive_combo | attack | 6 | 10 | no | ready (hood half up); wind-up: rears, hood fully flared, jaws wide hissing, glaive cocked back (concept 1); glaive sweep with a venom-light trail (concept 2); strike-bite: neck shoots forward as the blade lands, acid burst at the tip (concept 3); follow-through; recover |
| board_leap | signature | 8 | 9 | no | ready; deep crouch wind-up, hood flared, glaive low behind, grit; spring; airborne with the glaive overhead (concept 4); chop down with a trail; slam: blade into the ground ahead, acid burst, seed shockwave and dust; shockwave spreads; rises |
| brace | defense | 4 | 8 | no (holds) | drops into a low guard, glaive held across the front as a bar, hood spread as a threat, jaws parted; holds the last frame |
| death | death | 6 | 8 | no | hit recoil (head thrown back, hood snaps wide), stagger, knees buckle, kneels and topples back; lies still; eyes and the glaive's venom channel fade to dark, hood folds |

Parts: predator body (digitigrade legs, heavy banded tail, keel chest, massive shoulders), viper head with fangs and
forked tongue, wide war-hood with the eye-mark on the back, war-harness (crossed straps, studs, plated belt, torc,
three trophy skulls, bronze lamellar left pauldron, bone vambraces), team war-kilt front and back, fang-glaive
(alloy haft with bronze bands, curved alloy fang blade, glowing venom channel). FX (FX pass only): venom-light swing
arcs, acid burst at the blade, seed shockwave rings and motes, grit.

Cell 100 x 90 at 1x (200 x 180 @2x), pivot (50, 64): sized from the measured extents of every frame of every set in all
8 facings (left 47, right 48, up 62 with the airborne overhead glaive, down 22 with the slam blade reaching forward in
the facing toward the camera) plus a margin. The 3.5 m glaive is longer than the body is tall, so the cell is wide.

ORCH defaults (builder): new pose keys arc / hit / ring / fade / dust (effects, `_fx`, drawn only when K.FX); board leap
in place (apex 0.6 m in the sprite vs 1.1 m on the concept panel, glaive tilted back at the apex, slam blade angled
down) so the cell stays infantry-sized, no root motion; death crumples to the knees before toppling back (shorter fall);
at 1x only (K.HD false) two short team hip flaps are added beside the front and back kilt panels, because the first run
failed the verifier's team-colour count in the side facings (2 px in facings 3 and 7); @2x and the concept are
unchanged; also at 1x only the war-hood grows with its flare (up to 1.35x wide, 1.2x tall fully flared;
`HL.hood1x`) so the flare before a strike reads at game size (the first check showed the flared hood barely wider
than the folded one at 1x); fps values. The hood flare (Q8 A) is at 1.0 in every wind-up frame (combo frame 1, leap frame 1).

Files: `tools/art/g18_vh2_fang.gd` (model by ORCH; M4: NAME/SIZE_M/CELL/PIV, `_fx`, `mix`, `with`, `sets()`, 1x hip
flaps, 1x hood), `tools/art/g18_vh2_harness_lib.gd` (effect helpers, now skipped when K.FX is false);
`docs/g19/vhessar_v2/fang/` (sheets 1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).
