# Saboteur (Vhessar v2, infantry)

The sneaking Thrall, 2.27 m in the sneaking crouch (shot list size_m). Owner-approved concept sheet
`docs/g19/vhessar_v2/sheets/saboteur_v2_concept.png` (all v2 sheets approved 2026-12-10 15:59). Traces to: Q1 A predator
(slit acid eyes, fangs, forked tongue, long talons, scars), Q2 A Thralls 2.3 m, Q4 war-harness in scraps plus hooded
wraps (rag cowl, rag mantle with a team hem, spiral arm wraps, one strap, rope belt, bandolier, satchel of three seed
charges), Q7 A palette (crouch-hide dims its own scales to the near-black greens; the kit is untouched), Q8 A ambush
hunter, Q9 A biped with a tail, Q10 "a - NO horns" (no hood; the Thrall-caste ragged frill under the rag cowl, spine tips
through the tears), Q11 A. Kit (SPEC row): curved bone knife and seed charges. v1 set ids kept: knife (attack),
plant_charge (signature), crouch_hide (defense). The model is the approved one; M4 added only pose keys, effects and
the sets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing (body bob), the frill stirs under the cowl, forked tongue flicks, head turns (watching), tail sways, free claw shifts |
| sneak | move | 8 | 8 | yes | low stalking creep on the gait phase (ph = j/8, stride 0.7 m, low lift), crouched, head down, knife low, tongue tasting, tail level |
| knife | attack | 6 | 11 | no | ready; coils (wind-up: twisted away, knife drawn back beside the body, blade down, jaws parting); slashes across with a three-line arc (concept 1); follow-through; recover |
| plant_charge | signature | 8 | 8 | no | ready; kneels; sets the glowing seed charge (concept 2); arms it (the charge's rings pulse wide); backs away rising (0.35 m); backs further (0.7 m), arms coming up, the charge pulsing; shields its head (knife held in front, blade forward-down) as the charge bursts in an emerald blast (concept 2b, 0.8 m back); the blast dies away (faint ring, drifting motes) |
| crouch_hide | defense | 4 | 6 | no (holds) | crouches, the rag mantle closes round the body and the scales dim to the near-black camouflage, eyes to 0.1 (concept 3); the team hem stays visible on the mantle; holds the last frame |
| death | death | 6 | 8 | no | struck (head thrown back), stagger, knees buckle, kneels and topples back; lies still; eyes fade to dark, the knife falls across |

Parts: hunched predator body, viper head with fangs and forked tongue, the ragged frill under the rag cowl, scars, long
talons, harness scraps, the rag mantle (team hem), team loin-rag front and back, team rags on both upper arms, spiral
arm wraps, bandolier and the satchel of seed charges, the curved bone knife (hooked sickle, fang pommel), seed charges
(acid crystal in a bronze claw-cage on bone anchors). FX (FX pass only): the slash arc, the charge's pulse rings, the
emerald blast (glass lobes, shards, shock rings, debris), its dying ring and motes.

Cell 78 x 58 at 1x (156 x 116 @2x), pivot (39, 36): sized from the measured extents of every frame of every set in all 8
facings (left/right 36 with the blast ahead, up 34, down 18 with the body fallen back in the facing toward the camera)
plus a margin.

ORCH defaults (builder): new pose keys bx (the body backs away from the charge along its facing; the charge stays
put), cp / cpulse (a charge planted on the ground at the plant pose's hand point, pulsing), bp / bR (blast point and
radius; the sprite blast is at the planted charge, 2.7 m ahead of the body at 0.8 m back, radius 0.42 vs 0.55 on the
concept panel so the cell stays infantry-sized), fx "after"; the slash and blast effects now turn with the facing (the
concept placed them in the world frame, which only matched one facing) and the slash arc draws only in the FX pass;
1x readability from the shared Thrall kit (team rags widened 1.5x and the frill growing with its bristle at 1x only);
no root motion: plant_charge ends with the body 0.8 m behind its start (it holds there; the next set starts back at the
pivot); fps values.

Files: `tools/art/g18_vh2_saboteur.gd` (model; M4: NAME/SIZE_M/CELL/PIV, bx/cp/cpulse/bp/bR keys, fx "after", FX guard,
`sets()`), `tools/art/g18_vh2_harness_lib.gd` (thrall_kit 1x rags and frill, mix/with, effect helpers);
`docs/g19/vhessar_v2/saboteur/` (sheets 1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).

Fix (M5 review): rev-a rejected the sprites (Q10, NO horns): pale spikes stood up from the cowl in plant_charge f5-7
(facings 2-4) and knife f1 (facing 3). Part-toggled renders (fixer f1) showed two sources: the raised bone knife pointing
straight up behind the skull (the main "goat horn"; blast pose kd (-0.3, 0.2, 1.0), knife wind-up kd (-0.5, 0.8, 0.4)) and
upward frill spine tips poking through the cowl (the small second spike). Fixed at every LOD (1x, @2x and the concept
poses): the blast pose holds the knife in front of the head, blade forward-down (kd (0.8, 0.2, -0.8), ks (0, 0, -1)); the
knife wind-up draws it back beside the body, blade down (kd (-0.3, 0.6, -0.75), ks (1, 0, 0)); `harness_lib.frill()` has a
new `flat` option (default off; only the Saboteur sets it through `thrall_kit` `frill_flat`) that lays every spine
sideways-back and slightly down, with the top spines short and under the cowl. Before/after:
`/home/claude/vh18/v2/reviews/m5/saboteur_fix_compare.png`.

Fix 2 (M5 re-review): rev-c rejected crouch_hide (Q10, NO horns): in the held hide pose (f1-f3, facings 3-6) a pale
curved spike rose off the cowl and two pale-tipped nubs stood on the crown. Part-toggled renders (fixer f2: knife, frill,
cowl switched off one at a time, crouch_hide only, toggles removed after) showed the spike AND the facing-4 nubs are the
bone knife (raised hand, kd (1, 0, -0.2), curve side up: seen side-on it is the spike, end-on its tip and hook are the two
nubs); with the knife on, the flattened frill still left single pale tip pixels poking through the hump in hide f1-f3.
Fixed in the "hide" pose only (`tools/art/g18_vh2_saboteur.gd`, no lib or kit change): the knife arm hangs low and tucked
(ra [0.25, 0.15, 1.5]), blade straight down by the knee, curve turned back toward the body (kd (0.25, 0.1, -1.0),
ks (-1, 0, 0)), never above the cowl line in any facing; a new pose key `fold` (1.0 in hide, 0.0 in its start pose) skips
the frill (`thrall_kit` `frill: false`) once the mantle and cowl are closed (fold >= 0.5, hide f1-f3), so nothing pale
breaks the crown. crouch_hide f0 and every other set are unchanged (pixel diff: shapes identical, at most 2 levels on a
few pixels). Team mask px in crouch_hide equal or higher in every facing. Before/after:
`/home/claude/vh18/v2/reviews/m5/saboteur_fix2_compare.png`.

Fix 3 (M5 re-review 2): death: the knife drops from the hand at f2 and lies flat beside the feet (kdrop; was kd -> (0.2, 1, -0.1), blade stood up off the crown at facing 3 = horn read), arms flop out to the sides as it falls (they pointed at the sky: the dark spike on the crown at facing 3); crouch_hide: knife blade-down-and-out from f1 (kd (0.3, -0.5, -1)), so the ring pommel no longer floats free at 1x. Swept every cell (scratch/f3/sweep.py): 0 horn reads, 0 loose specks; idle/sneak/knife/plant_charge pixel-identical. Evidence: reviews/m5/saboteur_fix3_compare.png, saboteur_fix3_sweep.png; evidence/m6/saboteur-verify.log PASS.

Fix 4 (M5 re-review 3, ORCH): in death the arms now drop below the head line instead of spreading sideways (slack along the flanks in facings 0, 1 and 4; one forearm lies out to the left in facings 2-3 and angles up and out to the right in facings 5-7, always below the head) (one forearm stood end-on beside the head at facings 3, 4, 6 and 7, so the head showed two points), and the jaw falls nearly shut (0.15 in the held frame). Only the death set changed; every other set is pixel-identical to fix 3.
