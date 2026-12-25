# M5 re-review: saboteur (reviewer rev-c, independent)

**Verdict: REJECT** (item 9, NO horns)

The rev-a horn in plant_charge and knife is fixed. The same horn read is still present in **crouch_hide**, the defense set that holds its last frame, so it stays on screen the whole time the unit hides.

Method: own crops from the current sheets (timestamps 18:56-18:59), built with `revc_comp.py`, PIL NEAREST. I did not use the fixer's report or `saboteur_fix_compare.png`.
Verifier re-run: `saboteur-rereview-verify.log` = `VERIFY saboteur PASS checks=157`.
Fixer changes seen in `tools/art/g18_vh2_saboteur.gd`:
- `frill_flat: true` (applies to every set)
- plant_charge blast: knife in front of the head, blade forward-down
- knife f1: knife drawn back beside the body, blade down
- crouch_hide ("hide" pose) was not touched.

Crops (all under `/home/claude/vh18/v2/reviews/m5/`):
- 1x at 4x, 8 facings, frames 0/mid/last: `revc_sab_{idle,sneak,knife,plant_charge,crouch_hide,death}.png`, combined in `revc_sab_idle_sneak.png` and `revc_sab_crouch_death.png`
- every frame: `revc_sab_knife_all_1x.png`, `revc_sab_crouch_all_1x.png`, `revc_sab_pc_late_1x.png` (plant_charge f4-f7)
- @2x: `revc_sab_knife_2x.png`, `revc_sab_pc_2x_f13.png` (facings 1 and 3), `revc_sab_pc_late_2x.png`, `revc_sab_crouch_2x.png`
- head close-ups: `revc_sab_heads_2x.png`, `revc_sab_heads_1x.png`, `revc_sab_crouch_heads_1x.png` (1x at 10x), `revc_sab_backview_compare_1x6.png`

| # | Item | Looked for | Found |
|---|---|---|---|
| b | Horns (item 9) | paired or upright spikes on the head, all sets, all facings | **FAIL in crouch_hide f2-f3, facings 3-6** (finding 1). plant_charge f5-f7 and knife f1 are fixed: at most a 1-px dark crown peak with one pale pixel (`revc_sab_heads_1x.png`). |
| c | Weapon read | bone knife still reads | idle, sneak and knife: a pale sickle held in a visible green hand. knife f2-f4 slash forward. knife f1 facing 3: the blade is now hidden behind the body during the wind-up (note 3). |
| c | Scary / silhouette | | Ambush crouch, tail, dark cowl, open red jaw. Not a blob. `frill_flat` makes the cowl top smoother (note 2). |
| c | Team colour | | Team mask px per facing, minimum over frames: 5-22, all sets, all 8 facings (`crouch_hide` facings 0-1: 5-6 px, thin). |
| 1 | Faithful | vs `sheets/saboteur_v2_concept.png` | Rag cowl, mantle, satchel, bone sickle, team rags, tail and crouch all match. The PLANT CHARGE panel also shows the tail held high. |
| 6/7 | Wind-up, defense, death | | knife f1 coil. plant_charge f0-f4 kneel and set, f6 blast. crouch_hide dims and holds. death ends on its back, still. |
| 12 | Verifier | | PASS. |

## Findings
1. **REJECT: horns read on the head in crouch_hide.** File `saboteur_crouch_hide.png` (and `@2x`), frames f2-f3 (the held final pose), facings 3, 4, 5 and 6. f1 already shows it in facings 5 and 6.
   - **What:**
     - **Facing 5:** a pale, curved spike rises about 5 px at 1x from the top right of the hunched, dark cowl. Next to it is a dark point on the crown. The head and the knife hand are hidden, so it reads as a goat-like horn growing out of the head.
     - **Facing 6:** the same pale curved spike angles up and right from the top of the head.
     - **Facing 4:** two dark nubs with pale tips stand side by side on top of the cowl. That is a pair of upright head spikes.
     - **Facing 3:** a pale spike juts forward and up from the top of the snout, with a dark crown point behind it. This one is borderline; facings 4-6 are clear.
   - **Why:** checklist item 9 and SPEC Q10 ("a - NO horns"; no paired upward head spikes that read as horns, in any facing). This is the same class of defect rev-a rejected in plant_charge and knife, here in the set the fix did not touch.
     - crouch_hide has `hold_last: true`, so a hiding saboteur shows this pose for as long as it hides.
     - Compare `revc_sab_backview_compare_1x6.png`: in idle, sneak and knife, facings 5 and 6, the same pale knife sits at hand height on a visible green arm and reads as a weapon. In crouch_hide f3 it sits on top of the hump with no arm and reads as a horn.
   - **How to see:** `revc_sab_crouch_heads_1x.png` (1x at 10x, f2 and f3, facings 4-6), `revc_sab_crouch_2x.png` (@2x, f1-f3, facings 3-6), `revc_sab_crouch_all_1x.png` (facing 3-6 rows, f2-f3).
   - **Fix direction (not applied):** in the "hide" pose (`P.hide`, close/mant keys), tuck the knife low against the chest or beside the knee with the blade pointing down. Drop the pale-tipped nubs on the crown (rag or frill tips) below the cowl line, as `frill_flat` did for the other sets.
2. (note, deviation judged acceptable) `frill_flat: true` is global. The approved sheet's "frill spines through the rags" no longer break the cowl outline at 1x, so the cowl top is smoother than on the sheet.
   - I judge this needed for Q10 and not too far: the ragged mantle edge, tail and talons still break the silhouette.
3. (note) knife f1 facing 3: the knife is drawn back out of sight during the wind-up (`revc_sab_knife_2x.png`). The wind-up still reads from the coil and the open jaw, but the weapon is invisible in that frame.
4. (note) In plant_charge f5-f7 and knife, facings 1 and 2, the tail rises steeply behind the head as one tall green spike (`revc_sab_pc_late_2x.png`).
   - It is single, body-green and visibly joins the hip, and it matches the approved PLANT CHARGE panel, so it is not a horn. Watch it if the crouch_hide fix changes the tail.
5. (note) knife f0 and f5, facing 5: the knife points up beside the shoulder (`revc_sab_backview_compare_1x6.png`). The arm is visible, so it reads as a weapon, not a horn. Borderline; worth checking after the fix.
6. (note) The tongue is still not separable at @2x (same as rev-a note 2).
