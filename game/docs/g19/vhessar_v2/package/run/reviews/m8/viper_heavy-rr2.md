# viper_heavy (Viper Heavy): M8 RE-CHECK rr2 after s11i tail carry (r8k, two-key; I built none of it) - 2026-12-12

**Verdict: ACCEPT with notes** (0 REJECT. No regression against r8f's ACCEPT (`reviews/m8/viper_heavy-rr.md`). The tail is
carried low in every facing/frame of missile_pod and glaive_strike; no upright tail beside the hood. The low tail in
glaive_strike facings 5-6 touches the ground line but reads as a tail, not a strut. Death cannon angled down: lying weapon,
no strut read. r8f's level-glaive look is unchanged. 4 notes.)

Inputs: REVIEW_BRIEF_M8.md; r8f verdict; `board/handoff/s11i.md`; doc `$G/docs/g18/vhessar_v2/viper_heavy.md` (s11i pass);
board seq 365 (ledger.screen_horn_triage), 518 (sweep.gap2), 560 (m8.new_check_findings), 609 (s11i done).
Model `$G/tools/art/g18_vh2_viper_heavy.gd` mtime 06:16:06; sheets 06:16-06:22; evidence 06:22-06:24.

## Re-run numbers (mine vs the builder's)
| Check | r8k rr2 | Builder s11i (seq 609, evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY viper_heavy PASS checks=179` (`reviews/m8/viper_heavy-rr2-verify.log`) | PASS 179 (`evidence/m8/viper_heavy-verify.log`) | yes, `diff` identical |
| sweep `scratch/s11g_sweep.gd` from $G via `scratch/s11g_run.sh`, rc 0 | `reviews/m8/viper_heavy-rr2-sweep.json` / `-rr2-sweep.log` | `evidence/m8/viper_heavy-sweep.json` / `.log` | yes, JSON byte-identical (`cmp`), log identical (`diff`) |
| set frames 42: upright geo FAIL / horn / screen-horn / strut FAIL | 0 / 0 / 0 / 0 | 0 / 0 / 0 / 0 | yes |
| set-frame tail (`tail: true`) upright_geo entries | 0 | (11 -> 0 claimed) | yes |
| set-frame upright FX entries | 53 | 53 | yes |
| concept poses: horn / screen-horn / strut FAIL | 1 / 5 / 5 (poses only) | 1 / 5 / 5 | yes |
| strut WARN entries (`strut_warn_entries`) | 59 | "+9" on 50 | yes; doc text stale (N2) |
| tail_carry per frame | glaive_strike 0-5 and missile_pod 0-7: el -0.2 rad (el0 +0.12..+0.36), part 2, 122 faces | TEL -0.2, el0 +0.12..+0.36 | yes |

Pixel diff vs r8f's tiles (r8f's `reviews/m8/r8f_rr/t/*-1x_x2.png` vs mine made with the same tool, `reviews/m8/r8k_rr2/t/`,
per-cell script `reviews/m8/r8k_rr2/celldiff.py`): idle, walk, brace **0 px changed** (no regression possible there).
Changed: rotary_plasma (all cells, 3-49 px each, inside x57-95 y51-74 = body/sling), glaive_strike (all cells, 1-131 px,
tail area), missile_pod (all cells, 17-138 px, inside x57-95 y55-83: body/tail; the far missile/venom FX pixels are
unchanged), death frames 2-5 only (frames 0-1 identical in all 8 facings; 37-160 px per cell, cannon path).

## Rulings
1. **Tail low in every facing (missile_pod 0-7, glaive_strike 0-5, facings 0-7): YES, no upright tail beside the hood.**
   1x x2 old-vs-new and @2x: facings 0-2 the tail now runs right and level-to-down from the hip (r8f item 7's banded tail
   tip at hood-top height beside the hood in facing 0 is gone; the change box in missile_pod facing 0 sits exactly there);
   facing 3 down-right to the ground; facing 4 hangs down behind the legs; facings 5-6 lower-left; facing 7 level left at
   hip height. Sweep: 0 tail upright entries in set frames.
   Crops: `reviews/m8/viper_heavy-rr2-missile_pod-1x_x2_body_old_vs_new.png`, `viper_heavy-rr2-missile_pod-2x_body_r01234567.png`,
   `viper_heavy-rr2-glaive_strike-1x_x2_old_vs_new.png`, `viper_heavy-rr2-glaive_strike-2x_r01234567.png`.
2. **Builder's weakness, glaive_strike facings 5-6 (tail toward the ground line lower-left of the feet): reads as a TAIL,
   not a strut / extra leg. ACCEPT (note N1).** Measured at 1x (pivot/ground y 82): the tail's bright-green bands reach
   y 75-81, the cell's lowest opaque row is y 80-81, so the tip does touch the ground line: facing 5 f0 tip (65,79) at the
   lower-left end of the silhouette; facing 6 f0/f1/f5 tip (63,75)/(59,77)/(62,77) left of the feet (x 70-80); facing 6 f2
   tip (65,80) is the lowest-left pixel. Why not a strut: it is the bright green / black banded tapering serpent tail,
   continuous with the body's banding, ends in a point with no foot or pad, and (back views) points away from the camera
   rather than at it; the legs are dark armour. Weak point for the owner: facing 5 f2-f4 and facing 6 f3 the tail hangs
   straight down behind the legs to the ground, a central banded cone between the legs at 1x. I read it as a tail; it is
   the closest thing to a third-column read in the unit. Crop: `reviews/m8/viper_heavy-rr2-glaive_strike-r56_tail_zoom.png`
   (1x x4 and @2x x2, all 6 frames). The same carry shows in missile_pod facings 5-6 (all frames), same read.
3. **Death cannon angled down: no strut read. ACCEPT.** @2x facings 0-7 frames 0-5: the cannon is a long ribbed tube lying
   out to the side as the body collapses (facings 1-2 left, 5-6 right/down-right, 0 and 7 down-left under the body);
   facing 4 frames 4-5 no longer has a tube standing over the fallen hood (r8f-era cells changed at x92-104 only). Sweep:
   cannon entries LYING or WARN (facing 2 / 6 death 3: 0.63 / 0.67 m above the ground band; facing 5 death 5: 0.51 m),
   strut FAIL 0; death 5 facing 4 two blob_or_slant entries +0.06 / +0.07 m (not FAIL), as the doc says. Facing 5 frames
   2-5 the head end-on above the body is r8c's R3, unchanged in read. Crop: `reviews/m8/viper_heavy-rr2-rotary+death-2x_r01234567.png` (right half).
4. **Level glaive look r8f accepted: UNCHANGED.** In the old-vs-new 1x x2 every change box in glaive_strike sits on the
   tail (lower body/behind); the pale level glaive bar across the back at chest height in facings 4-6 frames 0-4, the flat
   venom ring in frames 2-3, and the low cross-body cannon are pixel-identical outside those boxes. Crop:
   `reviews/m8/viper_heavy-rr2-glaive_strike-1x_x2_old_vs_new.png` (old row above new row per facing, magenta = changed-px bbox).
5. **rotary_plasma slung glaive lowered (sling 0.25 -> 0.17): no horn, no strut read.** @2x facings 0-7: nothing new above
   the hood; facing 5 frames 2-4 the bolt streaks up-right beside the hood are FX, unchanged from r8f (K.FX, ledger rule:
   not a horn, as r8f item 7). Glaive tip strut WARN facing 6 (1.18-1.28 m above the ground band) is high on the body, not
   near the feet. Crop: `reviews/m8/viper_heavy-rr2-rotary+death-2x_r01234567.png` (left half).

## Notes
- N1: glaive_strike / missile_pod facings 5-6 the low tail touches the ground line (ruling 2). Owner-visible; tail read.
- N2: doc Known weaknesses still says "Strut warnings ... 50 entries in the sweep JSON"; the JSON now has 59
  (`strut_warn_entries`, `reviews/m8/viper_heavy-rr2-sweep.json`). The s11i section itself states +9. Doc-text mismatch only.
- N3: `$G/tools/art/g18_vh2_viper_lib.gd` mtime 06:17:43 falls inside the s11i build (sheets 06:16-06:22). `diff` against
  `scratch/s11g_lib_pre.gd` shows only add-only appends (s11g `tail_carry`, s12c grapple_hook variant); the heavy model does
  not call grapple. My sweep on the current lib is byte-identical to the builder's, so no effect found.
- N4: r8f notes 3, 5, 6, 8 (sweep side, sash-like glaive at 1x from behind, team colour, r8c N5-N7) carry over; idle, walk,
  brace are pixel-identical to r8f.

## What I looked for / found
Horn (anything above the hood): none new; FX only, as r8f. Upright tail beside the hood: none (ruling 1). Strut / extra leg:
tail at the ground line in back views reads as tail (ruling 2); death cannon lying (ruling 3). Faithful / scary at 1x:
unchanged from r8f; the low tail is closer to the concept's grounded serpent than the old raised tip.

## NOT_EXECUTED
- Builder crops `scratch/s11i_h_missile_pod_r0-7.png`, `s11i_h_missile_pod_body_r0-7.png`, `s11i_h_glaive_strike_r0-7.png` not
  read; my own crops of the same cells used. Builder probe `scratch/s11i_probe.gd` not re-run.
- Full-cell missile_pod @2x (far FX) and rotary_plasma / death 1x x2 tiles not Read as images (budget); those regions are
  covered by the pixel diff (FX unchanged vs r8f) and the @2x crops above. Death had no old @2x to compare.
- Palette guard, preview GIFs, contact sheet, team-colour count not re-run.
