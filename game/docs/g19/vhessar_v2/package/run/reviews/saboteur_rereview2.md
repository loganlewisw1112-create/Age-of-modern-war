# M5 re-review 2: saboteur (reviewer rev-d, independent)

**Verdict: REJECT** (item 9, NO horns: death, facing 3, frames f4-f5, the held corpse frame)

The crouch_hide horn that rev-c rejected is fixed, and plant_charge and knife stay clean. The death set still has a horn read that all earlier reviews missed. In facing 3 the bone knife stands straight up out of the top of the head, with a dark spike right beside it. death has `hold_last: true`, so the dead saboteur keeps that silhouette for as long as the corpse is on screen.

Method: my own crops from the current sheets (19:19-19:22), PIL NEAREST, grey ground. I did not use the fixer's report or any compare image.
- Scripts: `revd_comp.py` (composites), `revd_heads.py` (head-top close-ups), `revd_death_zoom.py` (full-figure close-ups), `revd_specks.py` (detached-pixel scan of every cell).
- Verifier re-run: `saboteur-rereview2-verify.log` = `VERIFY saboteur PASS checks=157`.

Crops (all under `/home/claude/vh18/v2/reviews/m5/`):
- **1x at 6x, every frame, all 8 facings:**
  - `revd_sab_1x_idle.png`
  - `revd_sab_1x_sneak_a.png` (f0-3) and `revd_sab_1x_sneak_b.png` (f4-7)
  - `revd_sab_1x_knife_a.png` (f0-2) and `revd_sab_1x_knife_b.png` (f3-5)
  - plant_charge: `revd_sab_1x_pc_a_fc0-3.png`, `revd_sab_1x_pc_a_fc4-7.png`, `revd_sab_1x_pc_b_fc0-3.png` and `revd_sab_1x_pc_b_fc4-7.png` (a = f0-3, b = f4-7)
  - `revd_sab_1x_crouch.png`
  - `revd_sab_1x_death_a.png` (f0-2) and `revd_sab_1x_death_b.png` (f3-5)
- **@2x at 3x, all 8 facings:**
  - `revd_sab_2x_crouch.png`
  - `revd_sab_2x_knife_a.png` and `revd_sab_2x_knife_b.png`
  - `revd_sab_2x_pc_{a,b}_fc{0-3,4-7}.png`
- **Close-ups:**
  - `revd_sab_heads_pc.png`: plant_charge f5 and f7, every facing, head top at 1x x8 next to @2x x4.
  - `revd_sab_heads_other.png`: crouch_hide f3 in every facing, plus death, knife, sneak and idle suspects.
  - `revd_sab_death_crouch_zoom.png`: whole figure for death f3, f4 and f5 at facing 3, death f5 at facing 7, and crouch_hide f3 at facings 5 and 6.

| # | Item | Looked for | Found |
|---|---|---|---|
| a | Horns (9) | Paired or upright head spikes, horn shapes, crown spikes; every frame and facing at 1x, and crouch/plant/knife at @2x | **FAIL in death f4-f5, facing 3** (finding 1). crouch_hide is fixed (note 2). In plant_charge f5-f7 the cowl has a single dark crown peak, 1-2 px (note 4). In knife, idle and sneak at facings 5 and 6, the blade sits on a visible arm at shoulder height (note 5). |
| b | Toy look / scariness | Silhouette breakers, palette, blob test | Not toy. Hunched predator crouch, long tail, talons, open red jaw with fangs in knife, plant_charge and death, near-black dimmed scales in crouch_hide. The cowl top is smoother than on the sheet because of `frill_flat` (note 7). |
| b | Knife reads as a weapon in the attack | knife f2-f5 | Yes. A pale sickle sweeps forward on a green arm, with a slash arc, in facings 0, 2, 3, 5, 6 and 7. In facings 1 and 4 it is shorter but visible. Wind-up f1: coil plus open jaw. The blade is hidden in facing 3 (note 6). |
| b | Team colour | Mask pixels per facing, minimum over frames | idle 8-22, sneak 7-22, knife 6-20, plant_charge 5-21, crouch_hide 6-20, death 9-13. The pale hem and belt rags read in all 8 facings. The thinnest are plant_charge facing 0 (5 px) and knife facing 2 (6 px). |
| b | Loose specks | Detached-component scan | A detached pommel ring in crouch_hide and death (note 3). The other detached pixels are the slash trail and the seed-charge or blast FX, which is intended. |
| c | Faithful to the concept | `saboteur_v2_concept.png` | Matches the concept: rag cowl and mantle, bone sickle, satchel, banded tail, mamba greens with dimmed crouch, acid-yellow eyes, red mouth. PLANT CHARGE kneels to the ground and BLAST puts out an emerald ring. CROUCH HIDE: closed mantle, dimmed scales, knife now tucked low. Deviations: `frill_flat` (Q10, accepted) and the knife held low in hide. Both are needed to remove horns. |
| 6/7 | Wind-up, defense, death | | knife f1 coil. plant_charge kneels and sets f0-f4, blast f6. crouch_hide dims and holds. death topples onto its back and lies still. |
| 12 | Verifier | | PASS checks=157 |

## Findings
1. **REJECT: horn read on the head in the death corpse pose.** File `saboteur_death.png` and `saboteur_death@2x.png`, frames f4 and f5 (f5 is the held last frame), facing 3. f3 at facing 3 already shows the blade's pommel floating above the head.
   - **What:** the body lies diagonally with the head at the top of the sprite.
     - At 1x a pale vertical spike, 3-4 px tall, rises straight up from the top of the head.
     - Beside it, to the right, is a dark spike of about 3 px.
     - Together they read as a pair of upright head spikes, one pale and one dark.
     - The arm that holds the knife is hidden behind the head, so nothing explains the pale spike as a weapon.
     - At @2x it is clearly the knife (dark grip, ring pommel at the tip), but it still stands vertically on the crown.
   - **Why:** checklist item 9 and SPEC Q10 ("a - NO horns"): no upright head spikes that read as horns, in any facing. This is the same class of defect that rev-a rejected (plant_charge and knife) and rev-c rejected (crouch_hide): a pale blade with no visible arm, standing up from the head. death has `hold_last: true`, so every saboteur corpse seen from facing 3 shows it permanently.
   - **Not a regression of fix 2.** The death keys are unchanged. In `tools/art/g18_vh2_saboteur.gd` the death `kd` lerps to `Vector3(0.2, 1.0, -0.1)`, which turns the blade straight up as the body falls. In the other facings (0, 1, 2, 4, 5 and 6) the raised blade sits on a visible arm, off to the side. In facing 7 it is hidden.
   - **How to see:**
     - `revd_sab_death_crouch_zoom.png`: top row, death f3, f4 and f5 at facing 3, 1x x8 and @2x x4.
     - `revd_sab_heads_other.png`: rows "death f5 fc3" and "death f4 fc3".
     - `revd_sab_1x_death_b.png`: facing 3 row, f4 and f5.
   - **Fix direction (not applied):** in the death keys, end `kd` pointing sideways or down (for example along the fall direction, or lying flat), not +Y. Or let the knife drop from the hand. Re-check death f3-f5 in all 8 facings after the change.
2. (note) **crouch_hide fixed.**
   - The knife is now tucked low by the knee with the blade down. It is visible beside the shins in facings 0-2 and 5-7, and hidden or at the feet in facings 3-4.
   - There are no pale spikes above the cowl in any frame or facing (`revd_sab_1x_crouch.png`, `revd_sab_2x_crouch.png`, `revd_sab_heads_other.png` crouch rows).
   - In f2-f3 at facings 5, 6 and 7 the closed cowl has one small dark rag peak, 1-2 px at 1x. It is single, dark, not paired and not pale, and it matches the ragged cowl on the concept CROUCH HIDE panel.
3. (note) **Loose specks: a detached ring pommel, about 5 px, floats free of the body.**
   - Where:
     - crouch_hide f1 facings 0, 1 and 2, f2 facing 1, and **f3 facing 5** (the held frame), below and to the right of the body.
     - death f2 facing 2 (left of the head).
     - death f3 facing 3 (above the head).
   - Cause: the blade or grip is hidden behind a limb while the pommel stays visible.
   - The crouch_hide cases are probably a side effect of fix 2's knife tuck.
   - They are small at game size, but they look like stray pixels.
   - How to see: `revd_specks.py` output, `revd_sab_1x_crouch.png` (f1 facings 0-2, f3 facing 5) and `revd_sab_death_crouch_zoom.png` (crouch_hide f3 facing 5).
4. (note) **plant_charge f5-f7 crown.**
   - Facings 0, 3, 4, 5, 6 and 7: a single dark cowl peak, 1-2 px at 1x, sometimes with one pale pixel next to it. None of them is paired.
   - Facings 1 and 2: the tall green tail rises behind the head. It is single and body-green, it visibly joins the hip, and it matches the approved PLANT CHARGE panel.
   - Not a horn. How to see: `revd_sab_heads_pc.png`.
5. (note) **Knife beside the shoulder in facings 5 and 6.**
   - Where: idle f0-f3, sneak f1-f3 and f5-f6, knife f0, f4 and f5. The pale blade points up beside the shoulder.
   - It is always held in a visible green hand or arm, beside the cowl and not on top of it, so it reads as a weapon.
   - Borderline; watch it if the death fix touches the shared arm keys.
   - How to see: `revd_sab_heads_other.png` rows knife f5 fc5, knife f4 fc5, sneak f2 fc5 and idle f0 fc5.
6. (note) **knife f1 (wind-up) at facing 3:** the blade is hidden behind the body. This carries over from rev-c note 3. The wind-up still reads from the coil and the open jaw.
7. (note) **`frill_flat` is global.** The sheet's "frill spines through the rags" no longer break the cowl outline at 1x. I judge this a deviation needed for Q10. The ragged mantle edge, tail, talons and open jaw still break the silhouette.
8. (note) **Verifier:** PASS checks=157 (`saboteur-rereview2-verify.log`).
