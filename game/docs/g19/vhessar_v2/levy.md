# Levy (Vhessar v2, infantry)

Thrall-caste cheap swarm infantry, the caste most likely to defect, 2.29 m (shot list size_m). Owner-approved concept
sheet `docs/g19/vhessar_v2/sheets/levy_v2_concept.png` (all v2 sheets approved 2026-12-10 15:59). Traces to: Q1 A
predator (slit acid eyes, fangs, forked tongue, long talons, scars), Q2 A Thralls 2.3 m (leanest caste, longest tail),
Q4 war-harness in scraps (one strap, rope belt, a bone shoulder plate), Q7 A palette, Q8 A pack hunt (the swarm),
Q9 A biped with a whip tail, Q10 "a - NO horns" (no hood; the Thrall-caste ragged frill), Q11 A (every unit bites).
Kit (SPEC row): bone-tipped spear and a small hide buckler. v1 set ids kept: spear_jab (attack), swarm_rush
(signature), huddle (defense). The model is the approved one; M4 added only pose keys, effects and the sets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing (body bob), the frill rises and settles, forked tongue flicks, head turns, tail sways, spear grounded and shifting |
| run | move | 8 | 13 | yes | low fast lope on the gait phase (ph = j/8, stride 1.35 m, high lift), bob, buckler arm pumping, spear slanted forward, frill half up, jaws parted |
| spear_jab | attack | 6 | 11 | no | ready (frill rising); wind-up: spear drawn back, frill bristling, jaws open; the lunge at full extension with venom streaks and an acid spark at the tip (concept 1); hold; pull back; recover |
| swarm_rush | signature | 6 | 12 | yes | the shrieking sprint: low, spear levelled, frill fully bristled, jaws wide, shriek arcs travelling out from the mouth, speed lines and kicked-up grit (concept 2); a seamless sprint loop on the gait phase (ph = j/6) |
| huddle | defense | 4 | 8 | no (holds) | crouches small behind the buckler, spear tucked, frill flat, eyes dimmed (concept 3); an acid burst as the guard comes up; holds the last frame |
| death | death | 6 | 8 | no | struck (head thrown back, frill flares), stagger, knees buckle, kneels and topples back; lies still; eyes fade to dark, frill flattens, spear falls across |

Parts: lean predator body (digitigrade legs, long whip tail), viper head with fangs and forked tongue, the ragged frill
(no hood), scars, long talons, harness scraps, team loin-rag front and back, team rags on both upper arms, the
bone-tipped spear (faceted haft, jagged bone head with back-barbs, butt spike, team rag under the head), the hide
buckler (torn hide on bone ribs, bronze boss, team rags). FX (FX pass only): jab streaks and the spark, shriek arcs,
speed lines, grit, the huddle burst.

Cell 84 x 66 at 1x (168 x 132 @2x), pivot (42, 43): sized from the measured extents of every frame of every set in all 8
facings (left/right 39 with the levelled spear in the jab and the rush, up 41, down 18 with the body fallen back in the
facing toward the camera) plus a margin.

ORCH defaults (builder): new pose key sh (the shriek arcs travel outward through the rush cycle); swarm_rush loops as a
sprint (a signature the game can hold while the rush lasts); every effect is skipped when K.FX is false (the jab streaks
and the rush grit were drawn in the body pass before); the rush's speed-line origin and grit now turn with the facing (the concept placed
them in the world frame, which only matched one facing); 1x readability from the shared Thrall kit (team rags widened 1.5x
and the frill growing with its bristle at 1x only, as the Thrall); fps values.

Files: `tools/art/g18_vh2_levy.gd` (model; M4: NAME/SIZE_M/CELL/PIV, FX guard, sh key, facing-turned rush FX, `sets()`),
`tools/art/g18_vh2_harness_lib.gd` (thrall_kit 1x rags and frill, mix/with, effect helpers);
`docs/g19/vhessar_v2/levy/` (sheets 1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).
