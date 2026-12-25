# ai_stalker (Fang Stalker): M8 independent review (r8b, two-key; I built none of it) - 2026-12-11

**Verdict: ACCEPT with notes** (0 REJECT findings, 9 notes). The mandibles are ruled NOT an extra-leg read, so nothing goes to the owner from this review.

Inputs: concept `sheets/ai_stalker_m8_concept.png`, doc `$G/docs/g18/vhessar_v2/ai_stalker.md`, sprites built 11:04:22 from model
`tools/art/g18_vh2_ai_stalker.gd` (mtime 10:55:55, before the build), handoffs s10.md / s10b.md, board seq 323/324/327/340/355/365.

## Re-run numbers (mine vs builder)
| Check | r8b (this review) | Builder s10b (evidence/m8, seq 355) | Match |
|---|---|---|---|
| verify | `VERIFY ai_stalker PASS checks=201` (reviews/m8/ai_stalker-verify.log) | PASS checks=201 | yes |
| 3D sweep `scratch/s10b_sweep.gd` from $G | 384 cells, 137 fail cells, strut 453 (all group "mandibles", z 0.45-2.08 m), legvis 0, bore 0, horn 0, scrhorn 0, leg_vis_min 0.21, worst 15.7 px pounce_impale f1 facing 1; 78 s (reviews/m8/ai_stalker-sweep.log, -sweep.json) | identical per-set lines, 51 s | yes: JSON equal after dropping secs/eye |
| eye `scratch/s10_eye.py` | 768 cells, 0 flags (reviews/m8/ai_stalker-eye.log) | 0/768 | yes |
| max gatling bore dot | 0.80 gatling_burst facing 1 f5 (sweep JSON rows) | 0.795-0.80 facing 1 | yes |

Fail cells by facing: 0:42, 1:43, 2:42, 3:5, 7:5 (camera-facing rows 0-2; idle/pounce/death also touch 3 and 7). Worst 5 all mandibles,
facing 1: pounce f1 15.7, skitter f1 14.2/14.1, pounce f3 13.8, skitter f1 13.4 px.

## Which sweep checks actually ran
- RAN: strut (only on `cand` groups `mandibles` and `gatling`; legs, lances, abdomen and rear-cap spikes are not strut candidates), legvis (8 legs), bore (gatling only), image eye check.
- NOT_EXECUTED (vacuous): horn and scrhorn. `build()` returns tags `legs, hull, cand, bores` and no `head` (model line 48);
  the sweep runs horn only `if tg.has("head") and r == 0` (s10b_sweep.gd line 171) and scrhorn only `if tg.has("head")` (line 199).
  The builder's "horn 0 scrhorn 0" means not run. Horns and upright paired spikes were judged by eye only (below).

## Rulings on the flagged items
1. **Mandibles and chin fangs strut-flagged in facings 0-2 of every set: ACCEPT as not a defect (not an extra-leg read).**
   - Seen: idle r1 f0 @2x, pounce_impale r1 f1 1x x2 and @2x (the worst cell, 15.7 px), all facing 0-2 cells in the 8 set sheets and the @2x rows 0-3.
   - They are a mirrored pair of short curved hooks hanging from the face, curling toward each other, with bronze fang tips that stop
     in the air (z 0.45-0.67 m) between the front lances. The legs are straight armoured spikes planted on the ground; the mandibles
     are inward-curving jaws, so they read as a pincer/jaw pair, not as a 9th and 10th leg. At 1x they are 2-4 px and sit inside the leg forest.
   - Faithful: the approved FRONT and HEAD panels hang the mandibles the same way, tips almost at the ground line.
   - Crops: reviews/m8/ai_stalker-death-1x_x2+flagged-montage.png (montage rows 2), ai_stalker-pounce_impale-2x_allrows_f0-3+r0123_f4-7.png (r1 f1),
     ai_stalker-idle+rear_guard-1x_x2.png, ai_stalker-skitter-1x_x2.png (rows 0-2).
2. **Bronze cog ring with a dark centre, disrupted facing 0 frames 2-5: ACCEPT as not a single-eye read.**
   - It is the gatling muzzle face seen off axis (dot <= 0.61): a notched bronze ring, unlit, 5 px at 1x, beside the multi-lens cluster.
     At 1x (disrupted sheet r0 f2-5) it is lost in the head's bronze clutter; at @2x it reads as a cog/barrel bundle.
   - The approved FRONT and GATLING v2 panels show the same bronze cog muzzle facing the camera, so it is the approved gun read.
   - The eye check found 0 flags. Watch item only: as the lens cluster dims in f3-5 the ring is the largest round shape on the face at @2x.
   - Crops: montage row 1 (disrupted r0 f2-f5 @2x) and the builder crop pasted at the bottom of ai_stalker-death-1x_x2+flagged-montage.png.
3. **Spiked rear cap seen from behind: ACCEPT as not a defect.**
   - Facings 4-6 (idle r4/r5/r6 f0 @2x, skitter r5 f3 @2x, all rear rows in the sheets): the five-segment abdomen shows open bronze
     segment bands converging to a small cap at the lower rim with a grey team plate and 2-3 px bronze spikes pointing down-back.
   - No single eye: no glow, the bands are open arcs, and the cap is at the rim, not centred. No strut: the spikes sit at abdomen height, far above the feet line.
   - Faithful to the approved BACK panel (segmented abdomen, team rear cap, spikes).
   - Crops: montage row 3; ai_stalker-mandible_tear+disrupted-1x_x2.png (r5/r6).

## Findings (all notes)
1. **Note (evidence): horn/scrhorn NOT_EXECUTED for this unit** (no `head` tag, see above). A tag-only `head` range in `build()` would let the seq 340 rule test the mechs.
2. **Note (mandibles): 453 strut flags in 137 cells are the approved jaw geometry**, ruled not-a-defect (ruling 1). The numbers will keep failing until the tool knows that group.
3. **Note (upright pairs by eye, the closest thing to a horn read): raised impaling lances.**
   - pounce_impale f1-f2 in facings 4-7: the two lances rise above the body as a "Y"/fan (clearest r5 f1, r5 f2, r6 f2, r4 f2).
     rear_guard f1-f3: crossed lance blades stand over the body (r0-r2 a single upright blade; r4 f3 an X/T).
     idle/skitter/gatling_burst rear rows (r4-r6) and skitter r2 f2-3, r3 f2/f6: raised lance femurs stand above the body line.
   - Not horns: they are jointed legs with thick armoured femurs and round bronze knee drums (the idle/skitter peaks are knees, not points);
     in pounce they are not parallel, carry barbs and move within 1-2 frames; they rise from the thorax front, not from the head.
     The approved BACK panel shows the two raised lances as an upright pair, the POUNCE IMPALE panel shows "lances cocked overhead"
     and REAR GUARD shows "lance blades crossed over the head".
   - Crops: ai_stalker-pounce_impale-2x_allrows_f0-3+r0123_f4-7.png (r4-r7 f1-f2), ai_stalker-prong-cells-2x.png
     (skitter r0f6, r2f3, r3f2, r3f6; rear_guard r1f2, r4f3), ai_stalker-rear_guard+death-2x_r0123+prong-cells.png.
4. **Note (wind-ups at 1x): mandible_tear and gatling_burst wind-ups are weak.**
   - mandible_tear: the head drop and mandible splay (f0) are not readable at 1x or @2x facing 0-3; the set reads close to idle
     plus green tear arcs at the front feet in f1-5. gatling_burst f0-1: the crouch is a few px; barrel spin-up glow is not visible at 1x;
     the firing frames f2-4 (dashed plasma stream) read clearly.
   - pounce_impale (coil f0, launch f1, airborne f2, strike f3, rings f4-6) and rear_guard (rears, holds) read well.
   - Crops: ai_stalker-mandible_tear+disrupted-1x_x2.png (left), ai_stalker-gatling_burst+mandible_tear-2x_r0123.png, ai_stalker-gatling_burst-1x_x2.png.
5. **Note (single eye by eye): dorsal lattice-core flare.** In mandible_tear all frames and pounce f3-7, facings 0-2, a bright green 3-4 px
   speck sits at the top centre of the thorax (AQ3 core flaring on attacks). It is irregular and sits on the back above the green multi-lens
   cluster, which stays visible; eye check 0/768. Not a single-eye read. The gatling bore in gatling_burst facing 1 (dot 0.80) shows no
   dark round bore at @2x; the face reads as the lens cluster plus turret. Crop: ai_stalker-gatling_burst+mandible_tear-2x_r0123.png.
6. **Note (death): ends slumped low on splayed legs, glow fully out by f5, holds.** The doc says "rolls and drops to the ground"; the roll is slight.
   Meets "lying or slumped still". Crops: ai_stalker-death-1x_x2+flagged-montage.png (top), ai_stalker-rear_guard+death-2x_r0123+prong-cells.png.
7. **Note (palette / 1x read): dark and muddy at 1x on a mid-grey ground; bronze reads orange-brown** (known b8 weakness). Strict orange
   (R>150, G<120, B<70, R-G>60) 0 px on all 8 1x sheets; verify PASS (no Machine colours outside the team mask). Team pixels per frame at 1x,
   minimum per facing per set: 17-62 px (lowest death facing 1 = 17, skitter facing 1 = 19); present in all 8 facings of every set (r8b_st.py output).
8. **Note (doc truth): the sets table matches the manifest** (8 sets; frames 4/8/6/6/8/4/6/6; fps 6/12/10/9/10/8/8/8; cell 200x150, pivot 100,112).
   Minor: the table says Loop "no" for the attacks, signature and death while the manifest has hold_last true for them.
9. **Note (process): `scratch/s10b_sweep.gd` mtime 10:59:15 is after the builder's stalker sweep log (10:56:52).** My run with the current file gives
   identical results, so it has no effect.

## What I looked for, and what I found
- **Strut / extra leg (8 sets, every frame, 8 facings at 1x x2; facings 0-3 at @2x):** only the mandibles land near the feet line (ruling 1).
  Lance hooks in facings 0-2 curl down beside the legs as the front pair of legs. Rear-cap spikes stay high. FX rings lie flat on the ground.
- **Horn:** finding 3 (raised lances, ruled not horns). Bolt streams in gatling_burst r4-r6 f2-4 rise as single dashed diagonals: FX projectiles, not paired, not horns.
- **Single eye:** rulings 2 and 3, finding 5. Eye check 0/768.
- **Mech legs:** armoured femurs, bronze knee drums and pistons, bladed tibias with lit runes, bronze ground spikes; leg_vis_min 0.21; they read as mech legs in every living frame.
- **Faithful:** low wide crouched spider, faceted thorax, dorsal hump, five-segment abdomen, raised front lances, head turret beside the lens cluster, palette and grey team plates all match the sheet.
- **Scary, not toy, at 1x:** broken, spiky silhouette of bladed legs; dark, not round or cute (finding 7 for muddiness).
- **Guns at @2x:** the gatling turret with its rotary bundle and the plasma stream read as a real weapon (gatling_burst @2x r0-r3).
- **Defense / disrupted / death:** rear_guard rears and holds; disrupted sags, splays, dims and holds; death per finding 6.

## Crops and logs (all in /home/claude/vh18/v2/reviews/m8/)
- Logs: ai_stalker-verify.log, ai_stalker-sweep.log, ai_stalker-sweep.json, ai_stalker-eye.log. Tools: r8a_tile.py, r8b_st.py.
- 1x x2 sheets (every frame, 8 facings), as read: ai_stalker-idle+rear_guard-1x_x2.png, -skitter-1x_x2.png, -gatling_burst-1x_x2.png,
  -mandible_tear+disrupted-1x_x2.png, -pounce_impale-1x_x2.png, -death-1x_x2+flagged-montage.png (singles also saved).
- @2x: ai_stalker-gatling_burst+mandible_tear-2x_r0123.png, ai_stalker-pounce_impale-2x_allrows_f0-3+r0123_f4-7.png,
  ai_stalker-rear_guard+death-2x_r0123+prong-cells.png, ai_stalker-prong-cells-2x.png, ai_stalker-flagged-montage.png.
- Built but not read on its own: ai_stalker-pounce_impale-2x_r0123.png (its content is in the allrows image).

## NOT_EXECUTED
- Sweep horn and scrhorn (the tool cannot run them for this unit). Contact sheet ai_stalker_contact.png and preview GIFs not viewed.
- @2x of idle/skitter/disrupted rows 0-3 (only flagged cells at @2x); @2x of rows 4-7 except pounce f0-3 and montage cells.
- One crop per flagged cell (137 cells): covered by the 1x sheets and @2x rows 0-3, not cropped one by one. guard/palette log not re-run.
- SUMMARY_r8b.md not written (single unit; the summary is in the final report).
