# Thrall (Vhessar v2, infantry)

The expendable labour caste, 2.3 m hunched (shot list size_m). Owner-approved concept sheet
`docs/g19/vhessar_v2/sheets/thrall_v2_concept.png` (all v2 sheets approved 2026-12-10 15:59). Traces to: Q1 A still a
predator (slit acid eyes, fangs, forked tongue, long black talons, raked scars), Q2 A Thralls 2.3 m (hunch 0.6), Q4
war-harness in scraps (one frayed strap, rope belt, bronze slave-collar with a chain stub, one cracked bone shoulder
plate, one trophy skull), Q7 A palette, Q9 A biped with a heavy tail, Q10 "a - NO horns" (no hood; a ragged frill of
uneven bone spines with torn membrane round the back of the head). Kit (SPEC row): bone-and-stone mattock and a
bone-slat basket of rubble. v1 set ids kept: tool_swing (attack), build (signature), cower (defense). The model is the
approved one; M4 added only pose keys, effects and the sets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing (body bob), the frill rises and settles, forked tongue flicks, head turns, tail sways, free claw shifts; mattock resting head-down |
| walk | move | 8 | 9 | yes | hunched trudge on the gait phase (ph = j/8, stride 0.8 m), bob, left arm swinging opposite the legs, mattock dragged, tail swaying, tongue tasting |
| tool_swing | attack | 6 | 10 | no | ready (frill rising); wind-up: mattock overhead in both hands, frill bristling, hissing (concept 1); the downswing with a venom-light trail; impact: the bone pick bites the ground, stone chips, grit and an acid burst (concept 2); follow-through; recover |
| build | signature | 8 | 8 | no | ready; raises the mattock; first blow: the base tier of a stepped block of bone and stone rises with venom-light seams, a seed ring and motes, chips fly; raises; second blow: the second tier; raises; third blow: the full block (concept 3); steps back, the block settled |
| cower | defense | 4 | 8 | no (holds) | drops small, arms over the head, frill flat, eyes dimmed, mattock kept (concept 4); holds the last frame |
| death | death | 6 | 8 | no | struck (head thrown back, frill flares), sags, knees buckle, pitches forward under the basket and lies still; eyes fade to dark, frill flattens, the mattock falls across |

Parts: hunched predator body (digitigrade legs, heavy banded tail), viper head with fangs and forked tongue, the ragged
frill (11 uneven bone spines, torn membrane; no hood), scars, long talons, harness scraps (as above), team loin-rag
front and back, team rags knotted on both upper arms, the bone-slat basket of rubble on carrying straps, the
bone-and-stone mattock (faceted bone haft, knapped stone head, bone tusk pick, bronze spikes). FX (FX pass only): swing
trail, stone chips and acid burst at the impact, grit, the build's seed ring and motes.

Cell 72 x 72 at 1x (144 x 144 @2x), pivot (36, 45): sized from the measured extents of every frame of every set in all 8
facings (left/right 34 with the block ahead, up 43 with the mattock overhead, down 25 with the body fallen forward in
the facing toward the camera) plus a margin.

ORCH defaults (builder): new pose keys arc (swing trail), grit, ntier (the build block stacks one tier per blow; the
lib's stepped_block takes the tier count, default 3 = the concept); chips/bursts/rings/motes now draw only in the FX
pass; at 1x only (K.HD false) the team rags are widened 1.5x (loin-rag, arm rags and their knotted tails: the first run
failed the team-colour count with 2-3 px in facings 2 and 3) and the frill grows with its bristle (up to 1.3x) so it
reads in the attacks at game size; @2x and the concept are unchanged; death falls forward (the basket is on the back);
fps values.

Files: `tools/art/g18_vh2_thrall.gd` (model; M4: NAME/SIZE_M/CELL/PIV, arc/grit/ntier keys, `sets()`),
`tools/art/g18_vh2_harness_lib.gd` (thrall_kit 1x rags and frill, stepped_block ntier, swing_arc, grit, mix/with, effect
helpers skipped when K.FX is false); `docs/g19/vhessar_v2/thrall/` (sheets 1x/@2x + masks, icon, manifest, contact
sheet, preview/*.gif).
