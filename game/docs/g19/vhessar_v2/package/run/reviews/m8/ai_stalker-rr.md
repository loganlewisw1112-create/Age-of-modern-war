# ai_stalker: M8 re-check after the horn sweep (r8e, two-key; I built none of it) - 2026-12-11

**Verdict: ACCEPT with notes, confirmed.** r8b's ACCEPT stands. The horn and screen-horn checks have now run and add no REJECT finding (0 REJECT findings, 4 notes).

Inputs: r8b verdict `reviews/m8/ai_stalker.md` (horn checks NOT_EXECUTED then), doc `$G/docs/g18/vhessar_v2/ai_stalker.md` section
"M8 head tag and horn sweep (s10d, s10f)", builder crop `scratch/s10f_st_groups_2x.png`, tag proof `scratch/s10f_st_tagproof.log`, board seq 327, 365, 477.
The sprites are unchanged since r8b. The s10d change was tags only, and the docs output was kept (doc and seq 477: 8 of 960000 px differ in a re-render, max delta 4).

## Re-run numbers (mine vs builder)
| Check | r8e | Builder s10f (evidence/m8/ai_stalker-sweep.json) | Match |
|---|---|---|---|
| sweep `scratch/s10f_sweep.gd` from $G via `scratch/s10f_run.sh` | 384 cells, 384 fail cells, 63 s (reviews/m8/ai_stalker-sweep-rr.json, -sweep-rr.log) | 384 / 384, 61 s | yes: JSON identical after dropping secs/eye |
| strut | 453 flags: idle 65, skitter 116, gatling 79, mandible_tear 40, pounce 54, rear_guard 10, disrupted 61, death 28; hard_fail_cells 137 | same; r8b found 453 in 137 cells | yes |
| legvis / bore / leg_vis_min | 0 / 0 / 0.21 | same | yes |
| mandibles (prong class) horn / scrhorn | 0 / 0 (no mandibles group in horn_by_group or scrhorn_by_group in any set) | 0 / 0 | yes |
| verify | not re-run (sprites unchanged; builder post-doc log `scratch/s10f_verify_ai_stalker_postdoc.log`) | PASS | NOT_EXECUTED by me |

Group totals, summed over the sets in my JSON (cells; worst). They are equal to the doc's table:
- abdomen scrhorn 48 (24.0 px, pounce f3 r1)
- fx horn 1 (0.39 m, disrupted f1 r0); fx scrhorn 50 (20.3 px, disrupted f2 r1)
- gun_fx scrhorn 3 (10.8 px, gatling f3 r5)
- lances horn 3 (1.19 m, rear_guard f3 r0); lances scrhorn 362 (21.5 px, pounce f1 r7)
- legs scrhorn 230 (24.7 px, death f5 r1)
- thorax horn 44 (0.35 m, pounce f3 r0); thorax scrhorn 324 (17.4 px, pounce f3 r1)
- turret horn 48 (0.62 m, disrupted f2 r0); turret scrhorn 382 (10.4 px, rear_guard f3 r0)
- turret_cables horn 9 (0.15 m, pounce f3 r0); turret_cables scrhorn 105 (4.3 px, mandible_tear f0 r0)

## Rulings by group (crop: `scratch/s10f_st_groups_2x.png`, the builder's worst cell per group; plus r8b's crops for the lances)
1. **thorax, turret, turret_cables (bulk; 3D horn worst 0.35 / 0.62 / 0.15 m, pounce f3 r0 and disrupted f2 r0): ACCEPT, not a horn read.**
   - In pounce f3 r0 the head is pitched down into the strike, so the faceted thorax and the squat gatling turret are the top of the silhouette.
   - The turret is one broad block with a rotary bundle. The cables are short arcs lying on it.
   - No thin upright pair. The turret is the owner's own design (brief).
2. **lances (limb), incl. the 1.19 m 3D horn in rear_guard f3 r0 and scrhorn worst pounce f1 r7 21.5 px: ACCEPT, not a horn read.**
   - rear_guard f3 r0: the lances are raised over the body and cross as an X, the "lance blades crossed over the head" of the approved REAR GUARD panel. They are thick jointed legs with knee drums, not two thin parallel prongs.
   - pounce f1 r7: the lances are cocked up and back over the thorax ("lances cocked overhead", approved POUNCE IMPALE panel). They are jointed, barbed and move within 1-2 frames.
   - Same judgement as r8b note 3, which saw every frame at 1x and pounce rows 4-7 at @2x.
   - Crops: `scratch/s10f_st_groups_2x.png` (top middle, top right), `reviews/m8/ai_stalker-pounce_impale-2x_allrows_f0-3+r0123_f4-7.png`, `reviews/m8/ai_stalker-rear_guard+death-2x_r0123+prong-cells.png`.
3. **legs (bulk, scrhorn 230 cells, worst death f5 r1 24.7 px): ACCEPT.**
   - The bent knees with bronze knee drums rise above the low crown, worst when the body slumps in death.
   - These are rounded joints spread around the whole body, not paired points on the head.
4. **abdomen (bulk, worst pounce f3 r1 24.0 px): ACCEPT.** It is the broad segmented abdomen, above the head on screen because the head dips in the strike.
5. **fx (worst disrupted f2 r1 20.3 px, 3D 0.39 m f1 r0) and gun_fx (gatling f3 r5 10.8 px): ACCEPT under ledger seq 365.**
   - disrupted: scattered green sparks and specks, with no line or pair.
   - gatling_burst f3 r5: a single dashed plasma bolt stream rising diagonally from the turret. It reads as a projectile, not a horn; r8b judged the same (rear rows f2-4).
6. **mandibles (prong class): horn 0, screen-horn 0 (this run).** The strut flags are unchanged (453 in 137 cells, all group mandibles). r8b ruling 1 (not an extra-leg read) still applies; I did not re-judge it.

## Findings (all notes)
1. **Note (crop resolution).** `scratch/s10f_st_groups_2x.png` is 489x576 with 9 cells, about 160 px per cell, so it is smaller than true @2x. It was enough to see the shape class of each group, but fine edges are lost. I made no @2x crops of my own for the Stalker (budget), and relied on r8b's @2x crops for the lances.
2. **Note (tool): hard_fail_cells 137 are all mandible strut cells**, ruled not-a-defect by r8b. The JSON will keep showing fails until the tool knows that group (r8b note 2).
3. **Note (closest horn-like read): the raised lances (ruling 2)**, as r8b note 3. They match the approved panels.
4. **Note (verify)**: not re-run by me, because the sprites are unchanged since r8b's PASS (checks=201).

## NOT_EXECUTED
- verify re-run (r8b PASS, checks=201; sprites unchanged per the tag proof).
- My own 1x or @2x Stalker crops. This re-check used the builder's group crop and r8b's crops.
- Eye re-run (r8b 0/768; sprites unchanged).
