# viper_marksman (Viper Marksman): M8 RE-REVIEW 2 after r8m REJECT F1 (r8n, two-key; I built none of it) - 2026-12-12

**Verdict: ACCEPT with notes** (F1 closed; 0 REJECT findings; 5 notes below. r8m rulings 2-9 stand: idle, walk, rail_shot,
overwatch_shot crops are pixel-identical to r8m's.)

Inputs: `REVIEW_BRIEF_M8.md`; r8m verdict `reviews/m8/viper_marksman-rr.md` + its crops; doc `$G/docs/g18/vhessar_v2/viper_marksman.md`
section "Sprite-stage changes (s11k ...)"; concept `sheets/viper_marksman_m8_concept.png` (read, panel 4 CLOAK CROUCH).
Model `$G/tools/art/g18_vh2_viper_marksman.gd` mtime 07:37:02; sheets 07:39:10-07:43:47 (after the model).
Crop tool: `reviews/m8/r8n_rr2/crop.py` (copy of r8m's, union alpha bbox per set, NEAREST, grey bg).

## Re-run numbers (mine vs builder s11k)
| Check | r8n | Builder (evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY viper_marksman PASS checks=179`, exit 0 (`reviews/m8/viper_marksman-verify-rr2.log`) | PASS 179 exit 0 | `diff` identical |
| sweep `scratch/s11k_sweep.gd` (md5 89da28ec...) via `scratch/s11h_run.sh` from $G as `scratch/s11k_pipe.sh`; out `reviews/m8/r8n_rr2/`; rc 0, 07:47:25-07:48:29, 0 SCRIPT ERROR (first attempt 07:47:12 rc 1: I passed a relative script path, Godot "File not found"; nothing ran) | set frames 42: horn 0, scr_horn 4, strut FAIL 8, **S11K_STOCK stock_strut_fail_entries 0**; upright_geo_fail_frames 0 (geo 29, fx 35); all 47: scr_horn 7, strut_fail_frames 13, warn 36; EQV 0.0000 m (`viper_marksman-sweep-rr2.log`, `-sweep-rr2.json`) | the same | JSON byte-identical (`cmp`), log identical (`diff`) |

JSON `ends` (stock/muzzle above the ground line, m) cloak_crouch 3 facings 0-7 stock 0.60/1.07/1.49/2.26/2.65/2.51/2.15/1.28,
muzzle 1.05/1.44/1.42/1.13/0.66/0.61/0.69/0.88: equal to the doc table. cloak_crouch 1-3, blade_strike 0-4, death 1: no strut
FAIL (rifle WARN only: crouch 1-3 facing 5 muzzle 0.83/0.66/0.61 m; blade 0-3 facings 4-7 0.90-1.26 m; death 1 facings 4-6 0.59-0.68 m);
`screen_horn` empty in every cloak_crouch / blade_strike / death frame.

1x lowest opaque pixel (alpha > 40, pivot y 66), cloak_crouch: facing 0 frames 0-3 = 69/68/69/69 (r8m-era sheet, measured from
r8m's crop: 69/71/75/76); facing 7 frames 2-3 69/69 (was 72/73); facings 5 72/73/73 and 6 70/71/72 frames 1-3 unchanged vs r8m.
Top of silhouette (same crops): facings 0 and 4-7 unchanged; facings 1-3 frames 1-3 1-3 px higher than at r8m (the butt forward-up at the chest).

## Frames looked at
- 1x x2 + @2x x1, every frame facings 0-7: `viper_marksman-rr2-cloak_crouch-1x_x2+2x_r0-7.png`, `-rr2-blade_strike-1x_x2+2x_r0-7.png`,
  `-rr2-death-1x_x2+2x_r0-7.png`.
- Zooms with a red feet-line tick at pivot y 66: `-rr2-crouch_r0156_f123-2x_x2_feetline.png`, `-rr2-crouch_r0156_f123-1x_x4_feetline.png`
  (facing 0 f1-3, 1 f3, 5 f1-3, 6 f3). Old vs new: `-rr2-crouch_r056_old_r8m_vs_new-1x_x2.png` (top 3 rows r8m, bottom 3 now).
- Other sets: `-rr2-idle+walk-1x_x2.png`, `r8n_rr2/rail_shot_1x.png`, `overwatch_shot_1x.png`, `rail_shot_2x.png`, `overwatch_shot_2x.png`
  are PIXEL-IDENTICAL to r8m's `-rr-idle+walk-1x_x2.png`, `-rr-rail_shot-1x_x2.png`, `-rr-overwatch_shot-1x_x2.png`, `-rr-rail_shot-2x_r0-7.png`,
  `-rr-overwatch_shot-2x_r0-7.png` (PIL difference bbox None): no regression; I did not re-view them by eye.

## Rulings
1. **F1 CLOSED.** cloak_crouch facing 0 frames 1-3: compact crouched mass, flat lower edge, no stroke under the body at 1x x4 or @2x x2;
   only the soft drop shadow reaches 2-3 px under the tick (lowest px 68/69/69 = same as frame 0, which r8m did not flag).
   The r8m stock stroke (rows 1 vs 4 of the old-vs-new crop) is gone; facing 7 frames 2-3 also lost its 3-4 px low end. Stock strut 0 in the JSON.
2. **New hold, horn: ACCEPT, not a horn.** Crouch facings 4-7 silhouette top unchanged vs r8m (numbers above); facings 5-6 frames 1-3 the butt
   is a short bronze bar slanted outward at the right shoulder, level with the hood edge, not above it (`-rr2-crouch_r0156_f123-2x_x2_feetline.png`
   tiles 51-63). Facings 1-3 frames 1-3: the butt forward-up at the chest raises the top 1-3 px (0.1-0.3 m) at the FRONT of the crouch, slanted,
   not in the head column; JSON screen_horn empty, upright_geo 0. Note (a): blade_strike facing 4 frames 0-1 (back view) a dark stick runs up-left
   from the left shoulder to about hood-top height (JSON stock 3.21/3.12 m, the highest stock of any facing); slanted ~45 deg outward, beside the
   hood, single, read at 1x x2 / @2x x1 only (`-rr2-blade_strike-1x_x2+2x_r0-7.png` row 4 tiles 1-2). Same place r8m item 4 ruled the blade stub;
   if the owner sees an antenna there, this is the cell.
3. **Faithfulness, rifle mostly hidden in cloak_crouch facings 0-1: NOTE, not a finding.** Panel 4 shows the rifle diagonal on the ground in
   front; now facings 0-1 show no rifle at 1x (crop rows 0-1); it shows as a bar along the body in facings 3 and 7 and as the shoulder butt in 5-6.
   Panel 4's core reads (drops low, hood folds, camo) are kept; the doc's option (a) evidence (`scratch/s11k_p*.log`, not re-run by me) says a
   grounded rifle fails strut in the facing it points at. Owner-visible departure; declared in the doc.
4. **Low tail y 70-73, cloak_crouch facings 5-6 frames 1-3: ACCEPT, not a strut.** Unchanged vs r8m (same lowest px); it is the tail lying behind
   the crouch, i.e. toward the camera in these back views, so it projects below the pivot. @2x x2 and 1x x4 (`-rr2-crouch_r0156_f123-*` tiles 51-63):
   banded dark/green, tapering to a point, continuous with the cloak edge, no foot shape. The sweep does not test the tail (crouch strut parts =
   rifle only, JSON). Note: panel 4 carries the tail raised behind; the sprite carries it low.
5. **blade_strike 0-4 and death 1 hold: ACCEPT.** No strut FAIL (stock or rifle) in the JSON; at 1x x2 / @2x no stroke below the feet in any
   facing (crop rows 0-7 cols 0-4; death row 0-7 col 1); death 1 facing 0 stock 0.60 m above the ground line. Horn: see note 2(a); other
   facings show the rifle as a slanted or level bar at chest/shoulder height. Note (b): in blade_strike facings 0-2 the rifle is barely visible
   (behind the body), so the two-weapon read of panel 2 is weaker; r8m item 3 (blade not visible) stands.

## NOT_EXECUTED
- Per-cell old-vs-new top/low comparison for blade_strike and death: my script mis-aligned r8m's grid (output discarded); only crouch compared.
- No zoom above @2x x1 of blade_strike facing 4 frames 0-1 or crouch facings 1-3 tops (budget). Builder crops `scratch/s11k_m_*` not read.
- Builder probes (`s11k_lite.gd`, `s11k_probe.gd`, p1-p10) not re-run; palette guard, preview, team-mask per facing not re-run.
