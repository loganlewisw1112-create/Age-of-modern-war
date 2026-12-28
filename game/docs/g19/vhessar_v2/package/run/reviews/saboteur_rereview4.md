**Verdict: ACCEPT with notes**

# M5 re-review 4: saboteur (reviewer rev-f, independent)

The rev-e REJECT (paired dark upright points on the head in death f4-f5 at facings 3, 4, 6 and 7) is fixed. In every death frame and facing, at 1x and @2x, the head ends in a single cowl/snout point. The fix-4 arms now lie out to the side or along the body, below the head line. I found no horn, upright head spike, paired nubs or crown points in any set. The other five sets are pixel-identical to the state rev-e reviewed (proof below), and I re-checked their head tops myself. What remains is minor and listed as notes.

## Method (own work only; no fixer report, compare image or sweep used)
- Sheets read from `game/docs/g18/vhessar_v2/saboteur/` (rendered 20:03-20:05, after rev-e's crops at 19:52).
- **Identity proof for the non-death sets:** I replayed rev-e's own composite script (`reve_sab_comp.py`, output redirected to `/tmp/revf_chk/`) on the current sheets and diffed it pixel by pixel against rev-e's saved crops in `reve_sab/`:
  - IDENTICAL: 1x idle (all 4 frames), 1x sneak (f0-7), 1x knife (f0-5), 1x plant_charge (f0-7, four files), 1x crouch_hide (f0-3), @2x knife, @2x plant_charge (both files), @2x crouch_hide. The output sizes also match, so each set's alpha bounding box is unchanged.
  - Changed: death only, at cells f2-f5 in all 8 facings. Death f0-f1 are unchanged.
  - Not covered by that proof: idle@2x and sneak@2x. rev-e made no @2x crop of those sets. My speck scan finds 0 detached pixels in both, and the fix only touched the death keys. I count them as unchanged but not proven.
- Scripts:
  - `revf_sab.py`: death 1x x8 and @2x x4 for every frame and facing, the game-size strips, and per-cell head-top crops (1x x6) of all six sets.
  - `revf_sab_runs.py`: split-top-row scan, written to `revf_sab/top_runs.txt`.
  - `revf_sab_specks.py`: detached-component scan of every cell at 1x and @2x, written to `revf_sab/speck_scan.txt`.
- Verifier re-run: `saboteur-rereview4-verify.log` = `VERIFY saboteur PASS checks=157`.

Crops (all in `/home/claude/vh18/v2/reviews/m5/revf_sab/`); I viewed every one:
- Death, every frame and facing:
  - 1x x8: `death_1x_x8_fc0-1.png`, `death_1x_x8_fc2-3.png`, `death_1x_x8_fc4-5.png`, `death_1x_x8_fc6-7.png`.
  - @2x x4: `death_2x_x4_fc0-1.png`, `death_2x_x4_fc2-3.png`, `death_2x_x4_fc4-5.png`, `death_2x_x4_fc6-7.png`.
- Death game size: `death_f5_gamesize_x2.png` (held f5, all 8 facings, 1x x2). The same strip at true 1x is `death_f5_gamesize_x1.png`.
- Head tops (each cell from its own topmost pixel, 1x x6): `heads_idle_1x_x6.png`, `heads_sneak_1x_x6.png`, `heads_knife_1x_x6.png`, `heads_plant_charge_1x_x6.png`, `heads_crouch_hide_1x_x6.png`, `heads_death_1x_x6.png`.
- Extra close-ups:
  - `zoom_pc_f5-7_fc1-4_1x_x10.png`.
  - `full_knife_crouch_fc1-2_1x_x5.png`. In fc1-fc2 the head-top window catches only the raised tail, so I viewed the whole figures.
  - `zoom_specks_death.png`.

| # | Item | Looked for | Found |
|---|---|---|---|
| a | Horns (Q10) | Upright head spikes, paired nubs, crown points; every frame and facing of every set at 1x; death at @2x | **None.** In death f3-f5 the head ends in one cowl/snout point in all 8 facings, at 1x and @2x. The split-top scan finds no split in the top 6 rows of any death f2-f5 cell at 1x. At @2x the only top-row splits are 1-px notches inside a single tip (note 6). The rev-e pairs are gone: fc4 x49/x55, fc3, fc6 and fc7. Other sets: only single dark rag peaks and the raised green tail (notes 4-5). |
| b | Loose specks | Detached components in every cell | Death: one 5-px dark talon "+" at 1x fc7 f3 (note 2), plus the @2x fc4 f2 rag fragment that rev-e already reported (note 3). Idle, sneak and crouch_hide: 0. Knife f2: the slash trail (intended). Plant_charge: the seed charge and its blast (intended). |
| c | Regressions | Toy look, death read, team colour | Not toy. Death reads as death in fc0-fc4 and fc7. fc5/fc6 are weaker (note 1). Team mask is present in every facing of the held frame (note 7). |
| d | Faithful to concept | Silhouette, rag cowl, raised tail, bone knife, mamba palette, dimmed crouch | Faithful. The mamba green, dark rag cowl/mantle, raised tail, bone sickle and dimmed crouch all match `saboteur_v2_concept.png`. The sheet has no death panel. `frill_flat` carries over and is accepted for Q10 (note 8). |

## Findings

1. (note) **Death read is weak in the back views fc5 and fc6, f4-f5 (held f5).** File `saboteur_death.png`.
   - The corpse projects near-vertical on screen, with one forearm out diagonally up and to the side of the shoulder: to the upper right in both fc5 and fc6. A vertical corpse reads less like a body on the ground than the belly-up corpses in fc0-fc3.
   - Compared with rev-e's state this is better: the symmetric "Y" of both arms raised is gone, and only one arm is out.
   - The raised arm starts at the shoulder, about a body-width away from the head, and ends in talons. It does not touch the head and does not pair with the head point.
   - Game size (`death_f5_gamesize_x2.png`, 6th and 7th figures): a slumped dark body with one limb out. Not a horn read, and not a reject.
   - See `death_1x_x8_fc4-5.png` row fc5, `death_1x_x8_fc6-7.png` row fc6, and `death_2x_x4_fc4-5.png`.
2. (note) **Detached 5-px dark talon "+" at death 1x, fc7 f3**, at x44-46 y23-25 of the cell. It sits 1 px off the right forearm's talons. At @2x the same talon is attached.
   - It appears in a single transition frame, about 0.1 s.
   - Game size: it reads as a claw tip, not a speck. Minor.
   - Related: at death @2x fc0 f4 a similar dark talon "+" hangs under the foot. It is 8-connected (not detached), and at 1x it is one pixel.
   - See `zoom_specks_death.png` (panels 1-3) and `speck_scan.txt`.
3. (note) **death@2x fc4 f2: detached dark rag fragment**, 115 px at x64-86 y74-81. rev-e reported it before as note 5, and it is still there after fix 4. It is not detached at 1x. Game size: invisible as a separate piece. Minor. See `speck_scan.txt` and `death_2x_x4_fc4-5.png` row fc4, f2.
4. (note) **Raised tail beside or above the head.** Unchanged pixels from rev-e's accepted state.
   - Where: idle, sneak, knife and crouch_hide at fc0-fc2, death f0-f1 at fc0-fc2, and plant_charge f5-f7 at fc1-fc2.
   - What: the long green tail rises behind the body. It is single, thick and tail-green, and it joins the hip. This matches the raised tail on the concept SIDE, 3/4, KNIFE, PLANT CHARGE and CROUCH HIDE panels.
   - In plant_charge fc2 f5/f7 the tail stands just right of the dark cowl point at about the same height. The two differ in colour (bright green against near-black) and in width, and the tail continues down to the hip.
   - Game size: it reads as the tail, not as a head pair.
   - See `zoom_pc_f5-7_fc1-4_1x_x10.png`, `full_knife_crouch_fc1-2_1x_x5.png` and `heads_sneak_1x_x6.png`.
5. (note) **Single dark rag peaks on the cowl.** These are 1-2 px single peaks, sometimes with one pale pixel:
   - plant_charge f5-f7 at fc3-fc4 (and fc1 f6);
   - knife fc4 f3-f4;
   - crouch_hide fc4-fc7 f1-f3.
   None is paired or pale-horned, and they match the ragged cowl on the concept. Game size: a ragged hood edge. See `zoom_pc_f5-7_fc1-4_1x_x10.png`, `heads_knife_1x_x6.png` and `heads_crouch_hide_1x_x6.png`.
6. (note) **@2x 1-px notches at the death head tip.**
   - The split-top scan finds two 1-px tips with a 1-px gap in the topmost row at @2x in three cells: fc0 f5 (x56 and x58), fc6 f3 and fc7 f3.
   - At x4 these are one tip with a ragged edge. At 1x they are a single pixel.
   - Game size and @2x: a single point. Not a horn.
   - See `top_runs.txt` and `death_2x_x4_fc0-1.png` / `death_2x_x4_fc6-7.png`.
7. (note) **Team colour in the held death frame.** Team-mask pixels in death f5 per facing:
   - 1x: 25, 21, 19, 10, 8, 8, 10, 11.
   - @2x: 63, 66, 43, 30, 26, 22, 23, 27.
   - The lowest counts are fc4 and fc5, at 8 px at 1x.
   - Game size: small hem and arm-rag patches, visible on every corpse in `death_f5_gamesize_x2.png`.
   - The verifier passes.
8. (note) **`frill_flat` carries over**, as rev-d and rev-e accepted. The frill spine tips no longer break the cowl outline as they do on the concept HEAD panels. This deviation is needed for Q10. The silhouette is still broken by the tail, talons, red jaw (in the attack sets) and ragged mantle. Not toy.
9. (note) **Doc wording, item 11.** `saboteur.md` fix-4 text says the arms "go slack along the flanks toward the feet".
   - In the sheets that holds for fc0, fc1 and fc4.
   - In fc2 and fc3 (f4-f5) one forearm lies out horizontally to the left.
   - In fc5 and fc6 one forearm angles out to the upper right (finding 1).
   - In fc7 one forearm angles out to the upper right too, and a second is stubbier.
   - All of these stay below the head line, so the Q10 goal of the fix is met, but the wording overstates. The sets table (death 6 frames, 8 fps, no loop, "lies still") matches the manifest.
10. (note) **Jaw.** Death f4-f5 shows a narrow maroon slit on the head (nearly shut) in fc0-fc4 and fc7, as the fix states. No open-jaw pair reads at the crown.
11. (note) **Verifier:** `python3 verify_v2.py saboteur` gives `VERIFY saboteur PASS checks=157` (`saboteur-rereview4-verify.log`).
