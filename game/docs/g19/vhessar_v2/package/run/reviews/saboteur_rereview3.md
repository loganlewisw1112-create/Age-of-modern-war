**Verdict: REJECT**

# M5 re-review 3: saboteur (reviewer rev-e, independent)

Rejected for item 9 / SPEC Q10 ("a - NO horns"). The pale knife on the crown is gone from death (the knife now lies on the ground in f2-f5). But the new "arms flop out" pose put a **pair of dark upright points on top of the head** in the held corpse frame (death f4-f5) at facings 3, 4, 6 and 7. The worst is facing 4. These pairs were not in the pre-fix-3 death (rev-d's `revd_sab_1x_death_b.png` shows one head peak plus the knife on an arm), so fix 3 caused them. crouch_hide, knife, plant_charge, idle and sneak are clean of horns.

Method: my own crops from the current sheets (all re-rendered 19:44-19:46), PIL NEAREST on a grey-green ground. I did not use any fixer report, compare image or sweep image. Scripts: `reve_sab_comp.py` (composites), `reve_sab_zoom.py` and `reve_sab_heads.py` (close-ups and game-size strip), `reve_sab_scan.py` (detached-pixel scan of every cell at 1x and @2x; output in `reve_sab/speck_scan.txt`), and `reve_sab_peaks.py` (contour spike heuristic; too strict, missed the fc4 pair, not relied on). Verifier re-run: `saboteur-rereview3-verify.log` = `VERIFY saboteur PASS checks=157`.

Crops (all in `/home/claude/vh18/v2/reviews/m5/reve_sab/`):
- 1x x6, every frame, all 8 facings: `1x_idle.png`, `1x_sneak_f0-3.png`, `1x_sneak_f4-7.png`, `1x_knife_f0-2.png`, `1x_knife_f3-5.png`, `1x_pc_f{0-3,4-7}_fc{0-3,4-7}.png` (4 files), `1x_crouch.png`, `1x_death_fc0-3.png`, `1x_death_fc4-7.png`.
- @2x, all 8 facings: `2x_death.png` (x2), `2x_crouch.png` (x3), `2x_knife.png` (x2), `2x_pc_f0-3.png` and `2x_pc_f4-7.png` (x2).
- Close-ups: `zoom_death_f4f5_top.png` (1x x8 next to @2x x4, every facing), `heads_death_f3-5_fc3-7.png` (head tops, 1x x12 next to @2x x6), `zoom_crouch_f2f3_top.png`, `gamesize_x2.png` (death f5, crouch_hide f3 and knife f3, all facings at 1x x2).
- Coverage, to be honest about it: I built every crop above. Within the budget I viewed all of them except `1x_sneak_f0-3.png`, the two `1x_pc_f0-3_*` files, `2x_crouch.png` and `2x_pc_f0-3.png`. For those sets I relied on the other frames of the same set, the crouch close-up and the speck scan.

| # | Item | Looked for | Found |
|---|---|---|---|
| a | Horns (Q10) | Upright head spikes, paired nubs, crown spikes; every frame and facing at 1x, death/crouch/pc/knife at @2x | **FAIL: death f4-f5 at fc3, fc4, fc6 and fc7, paired dark points on the head** (finding 1). The crouch_hide, knife and plant_charge crowns have single dark peaks only (notes 3-4). |
| b | Loose specks | Detached components in every cell | No pommel specks anywhere: crouch_hide and death are clean at 1x. One dark rag piece is detached at death@2x fc4 f2 (note 5). The knife f2 detached pixels are the slash trail. The plant_charge ones are the seed charge and its blast. Both are intended. |
| c | Regressions | Toy look, death read, knife as a weapon, team colour | Not toy. The death still reads as a death in most facings, but at fc5 f4-f5 it is weak (note 2). The knife reads as a weapon (note 6). The team-colour rags and hem are visible in every facing of my crops. I did not re-count the mask pixels; the verifier counts them and passes. |
| d | Faithful to concept | Silhouette, cowl, knife, tail, palette, dimmed crouch | Faithful. The knife now drops in death, and there is no death panel on the sheet to compare against. The `frill_flat` deviation carries over (note 7). |

## Findings

1. (REJECT) **Paired upright dark points on the head in the held corpse frame: a horn read (item 9, Q10).** File `saboteur_death.png` and `saboteur_death@2x.png`, frames f4 and f5 (f5 is held: `hold_last: true`), facings **4** (worst), **3**, **6** and **7**.
   - **What:** in the 1x pixel map of f5, the top rows of the silhouette are two separate near-black points, each about 3 px tall, with see-through gaps between them at the top:
     - fc4: x49 and x55, rows 16-18, with a 3 px gap. The maroon mouth is off to the left side, so the pair does not read as open jaws. It reads as two ears or horns on a round head.
     - fc3: x47 and x54, rows 11-13.
     - fc7: x24 and x29-30, rows 10-12.
     - fc6: x21-23 and x27-29, rows 15-18.
   - At @2x the same pairs stay. In fc3, fc4 and fc6 one point is a narrow dark spike right beside the head, most likely the flopped forearm and talons seen end-on, and the other is the head/cowl peak.
   - At game size (`gamesize_x2.png`, 5th and 7th figures in the death row) the fc4 and fc6 corpses show a small head with two pointed "ears".
   - **Why:** "no paired upward head spikes that read as horns, in any facing". This is the same class of defect as all three earlier rejections, now with a dark pair instead of the pale knife. It sits on the permanent corpse frame.
   - **Regression from fix 3:** before fix 3, fc4 f5 had a single head peak with the knife held out to the right on an arm, and fc6/fc7 had one peak (`revd_sab_1x_death_b.png`). The new arm keys (`ra`/`la` "flop out to the sides" in `game/tools/art/g18_vh2_saboteur.gd`, death loop) put a forearm upright beside the head in these views.
   - **How to see:** `reve_sab/heads_death_f3-5_fc3-7.png` (rows fc3, fc4, fc6, fc7; columns f4 and f5), `reve_sab/zoom_death_f4f5_top.png` (fc3, fc4, fc6, fc7), `reve_sab/1x_death_fc4-7.png` (fc4 and fc6, f4-f5), `reve_sab/gamesize_x2.png`.
   - **Fix direction (not applied):** keep the arms below the head line in every facing, for example flopped down or out along the ground plane, not raised. Then check death f3-f5 head tops in all 8 facings, at 1x, for any second point.
2. (note) **Death read.**
   - fc0-fc3 and fc7: a clear stagger, buckle and topple to a belly-up corpse with splayed limbs. The knife lies on the ground in f2-f5 (fc0-fc4).
   - fc5 f4-f5 (back view): the corpse is near-vertical on screen, with both arms raised in a "Y" above the shoulders. It reads more like a figure standing with its arms up than like a body on the ground. The old fc5 also had raised arms, so this is not a new failure, but fix 3 made the "Y" more symmetric.
   - Not a reject by itself. See `1x_death_fc4-7.png`, row fc5.
3. (note) **crouch_hide: no horns and no specks.**
   - The cowl top has single dark rag peaks of 1-2 px: in fc5 at f2-f3, and in fc6 and fc7 at f3. None is paired or pale. They match the ragged cowl on the CROUCH HIDE panel.
   - The pommel specks rev-d reported are gone. The speck scan finds no detached pixels in any crouch_hide cell at 1x or @2x.
   - See `zoom_crouch_f2f3_top.png` and `1x_crouch.png`.
4. (note) **plant_charge f5-f7 crown.**
   - A single dark cowl peak, sometimes with one pale pixel, at fc0 and fc3-fc7.
   - In fc1 and fc2 the green tail rises behind the head. It is the tail on the concept PLANT CHARGE panel and visibly joins the hip.
   - No pairs at 1x or @2x. See `1x_pc_f4-7_fc0-3.png`, `1x_pc_f4-7_fc4-7.png` and `2x_pc_f4-7.png`.
5. (note) **death@2x fc4 f2: detached dark rag fragment**, 115 px (about 23x8 px at @2x), at x64-86 y74-81 of the cell. It is rag-robe dark and separated from the body by a gap of about 1 px. It is not detached at 1x. Minor. See `reve_sab/speck_scan.txt` and `2x_death.png` row fc4, f2.
6. (note) **knife reads as a weapon.**
   - Wind-up f1: coil with the blade drawn back in fc1, fc2, fc5 and fc6. In fc3 and fc4 the blade is hidden (carried over from earlier reviews).
   - Strike f2: a pale sickle with the slash trail in fc0, fc1, fc2, fc3, fc5, fc6 and fc7.
   - Follow-through f3-f5: the blade is held forward in fc0, fc2, fc3 and fc7. In fc5 and fc6 it is beside the shoulder in a visible green hand, not on the head.
   - No head spikes in any knife frame. In fc4 f2 @2x there is one single dark crown peak.
   - See `1x_knife_f0-2.png`, `1x_knife_f3-5.png` and `2x_knife.png`.
7. (note) **`frill_flat` carries over.** The frill spines no longer break the cowl outline as they do on the sheet. I accept this as needed for Q10, as rev-d did. The silhouette is still broken by the tail, talons, open red jaw and ragged mantle. Not toy.
8. (note) **Verifier:** `python3 verify_v2.py saboteur` gives PASS checks=157 (`saboteur-rereview3-verify.log`).
