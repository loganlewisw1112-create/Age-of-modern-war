# viper_heavy (Viper Heavy): M8 independent review (r8c, two-key; I built none of it) - 2026-12-11

**Verdict: REJECT** (1 REJECT finding, F1: the glaive stands above the hood as a single upright spike in the back views of
glaive_strike. Geometry, so by the ledger rule (seq 365) it must be fixed. It is a builder fix, not an owner question. 7 notes.)

Inputs: concept `sheets/viper_heavy_m8_concept.png`, doc `$G/docs/g18/vhessar_v2/viper_heavy.md`, model
`tools/art/g18_vh2_viper_heavy.gd` (mtime 11:46, before the sheets at 11:46-11:51 and the builder sweep at 11:52), handoffs
s11c.md / s11d.md, board seq 340 / 365 / 397, GOAL_M8.md log 11:40.

## Re-run numbers (mine vs builder)
| Check | r8c (this review) | Builder s11d (evidence/m8, seq 397) | Match |
|---|---|---|---|
| verify | `VERIFY viper_heavy PASS checks=179` (reviews/m8/viper_heavy-verify.log) | PASS checks=179 | yes |
| 3D sweep `scratch/s11c_sweep.gd`, run from $G (s11c_pipe.sh line), rc 0, 24 s | 42 set frames: horn3D 0, screen-horn 0, strut FAIL 0; yaw eqv 0.0000 m; 47 frames incl. 5 concept poses: scr_horn 5, horn 1 (pose:missile_pod +0.66 m), strut FAIL frames 5, strut warn 50 (reviews/m8/viper_heavy-sweep.log, -sweep.json) | the same | yes: the JSON is byte-identical (cmp), the log is identical |

The horn and screen-horn checks DID run for this unit (per-frame crown values; pose:missile_pod gives a real 3D horn hit), so
"0" here is a measured 0. It only covers the 0.35 m head column; F1 lies outside it, which is why the numbers pass.

## Findings
1. **REJECT: horn read, glaive_strike, the glaive stands above the hood as a single upright spike (facings 5-7, frames 0-4).**
   - Where (`viper_heavy_glaive_strike.png`): facing 6 frames 0, 1, 2, 4; facing 5 frame 2; facing 7 frames 0, 1, 3, 4.
   - What: from behind, the haft rises out of the top of the hood and stands 18-36 deg from vertical with its bronze leaf head
     on top. At 1x it is a thin dark line with a tan tip growing out of the hood crown (facing 6) or out of the back of the
     head (facing 7, where the snout points right and the glaive rises right over it). Facing 5 frame 2 is a near-vertical pole
     on the hood's left rim, about 2x the hood height. It holds for 4 of the 6 frames (frame 3 is the level sweep), so for about
     0.4 s in three facings the Viper has a spike on its head. That is the shape the owner rejected the Saboteur for (weapon
     geometry above the head).
   - Numbers (builder probes `scratch/s11d_g3.log`, `s11d_g4.log`, rows for the chosen gyaw/glift): facing 6 a 31 / 29 / ~26 / 18
     deg in frames 0 / 1 / 2 / 4, tip 1.3-2.0 m above the head point; facing 7 a 34 / 33 / 36 deg in frames 0 / 1 / 3, tip
     0.9-1.0 m right of and 1.3-1.9 m above the head point (frame 3 tip 1.65 m left); facing 5 frame 2 a 3-7 deg, up +1.8-1.9 m.
   - Facing 7 is NOT in the builder's declared residual list; by eye it is as strong as facing 6 (frame 3 most).
   - Not faithful either: the approved GLAIVE STRIKE panel holds the glaive level in a flat sweep at waist height. Frames 0-4
     are a raised cock that the sheet does not show.
   - Fix (builder, by pose): the trade-off in the doc is real (more `gyaw` enters the head column in facing 7, less `glift` puts
     the tip on the ground line in facings 1-2), so turning the raised glaive further will not solve it. Change the wind-up so
     the glaive stays level or low, like the concept's flat sweep (for example cocked back across the body at chest height).
     Target: in facings 4-7 no glaive point above the hood-top line within about 45 deg of vertical; in facings 0-3 the tip
     above the knee line (strut rule). Then re-run the sweep and look at the 1x cells again.
   - Crops: `reviews/m8/viper_heavy-glaive_strike-2x+1x_r5r6r7r0_f0-4.png` (@2x x2 and 1x x4, facings 5, 6, 7 frames 0-4),
     `reviews/m8/viper_heavy-glaive_strike-1x_x2.png` (whole set).
2. **Note (horn, pairing): the one-handed raised cannon in glaive_strike facing 5 frames 0-2 and 4.** Ruled below (R2): not a horn
   on its own. With the glaive raised on the left it frames the hood with two upright shapes (clearest facing 5 frames 1 and 2),
   which makes F1 worse. Re-check after F1. Crop: the F1 montage, row 1.
3. **Note (team colour): glaive_strike facings 1-2 and death facing 1.** The minimum team-mask px per frame at 1x is 6 (glaive
   facing 1), 4 (glaive facing 2) and 6 (death facing 1). The other sets have 18-65 px in every facing. The cannon and glaive arm
   cover the pauldron caps. The verifier checks only idle frame 0 and the move cycle, so it passes. Evidence: r8c mask count
   (call 24, method of r8b_st.py).
4. **Note (doc truth): strut warnings.** The doc says "49 entries in the sweep JSON"; `strut_warn_entries` is 50 in both JSONs.
   The sets table matches the manifest (7 sets; frames 4/8/6/6/8/4/6; fps 4/9/10/10/9/8/8; cell 152x116, pivot 76,82; hold_last
   for attacks/signature/brace/death).
5. **Note (death end pose): facing 3 frame 5.** The cannon ends pointing up-left at about 45 deg from the body (lying on the
   ground, pointing away from the camera). It is thick, banded and far from the head, so it is not a horn or strut. It looks less
   like "lies to the side" than in the other facings. Crop: `reviews/m8/viper_heavy-flagged+r0123-2x.png` (last row).
6. **Note (wind-ups at 1x):** rotary_plasma frames 0-1 show the hood flare, but the barrel spin-up glow does not read at 1x.
   missile_pod frames 0-2: the brace reads, the hatch opening does not read at 1x; the launch flash and the climbing missiles in
   frames 3-4 do. The glaive cock is visible (that is F1). Crops: the 1x x2 sheets.
7. **Note (1x read):** the unit is small at 1x (about 56x48 px of body) and dark and muddy on a mid-grey ground. The bronze hood
   rim reads as an orange ring around the head in facings 0-3, which works as the caste mark. Strict orange (R>150, G<120,
   B<70, R-G>60): 0 px on all 7 1x sheets. No Machine grey outside the team mask (verify PASS).
8. **Note (glaive facing 0 frame 3):** the glaive swings up steeply at the far right of the body for one frame between two level
   frames, with the swing trail. It is far from the head, so it is not a horn. If F1 is fixed by changing the arc, re-check it.

## Rulings on the declared residuals
- **R1. Glaive lean, glaive_strike frames 0-4, facings 5-7: horn read, REJECT (F1)** for facing 6 frames 0, 1, 2, 4, facing 5
  frame 2 and facing 7 frames 0, 1, 3, 4. **Not a horn read** for facing 5 frames 0, 1 and 4 (50-56 deg, reads as a spear held
  out diagonally) and facing 7 frame 2 (62 deg). Crop: `reviews/m8/viper_heavy-glaive_strike-2x+1x_r5r6r7r0_f0-4.png`.
- **R2. Raised one-handed cannon, upright tube at the right of the hood, facings 5-6: NOT a horn read on its own.** It is a thick
  ribbed tube with bronze bands and a lit coil, it rises from the right shoulder, not the head, and its top is about level with
  the hood rim (facing 5) or lower and diagonal (facing 6). See F2 for the pairing with the glaive. Same crop, rows 1-2.
- **R3. Death facing 5 frames 3-5, pointed shape at the top of the fallen body: NOT a horn, ACCEPT.** At @2x it is the Viper's own
  head, seen end-on from behind as the body falls back. It is green-scaled with a dark snout tip and framed by the spread hood.
  It is single and body-coloured, and the tail is separate at the lower left. Facing 6 frames 2-3 and facing 7 frames 3-5 show
  the same head from the side, with the open red mouth. Crop: `reviews/m8/viper_heavy-flagged+r0123-2x.png` (rows 1-2).
- **K.FX checks (ledger, judged by crop):**
  - rotary_plasma facing 5 frames 2-4: a single dashed acid-green bolt streak rises beside the hood's right rim from the muzzle,
    for 3 frames. It is a glowing projectile, not geometry and not paired. **Not a horn.**
  - missile_pod facing 4 frames 3-4: a missile cluster appears above the head, detached by a clear gap of about 1 m and glowing.
    **Not a horn.**
  - Crop: `reviews/m8/viper_heavy-flagged+r0123-2x.png` (rows 2-3).

## What I looked for, and what I found
- **Horn (anything standing above the hood or head), every frame of 7 sets at 1x x2:**
  - idle, walk and brace: nothing above the hood. The pod sits below the hood top at the right shoulder. The tail tip in facing 1
    reaches the hood-top height behind the body; it is green-banded and a body width away from the head.
  - rotary_plasma and missile_pod: FX only (ruled above).
  - glaive_strike: F1, F2, F8.
  - death: R3.
- **Strut / extra leg:** no weapon lands on the feet line as a leg in any living frame. The cannon in death lies on the ground
  (death pose). Sweep strut FAIL 0.
- **Single eye:** that rule is for the mechs and the Trooper. Here, no lone round glow or bore reads as an eye. The rotary barrel
  cluster seen end-on (rotary_plasma facing 0) reads as a barrel bundle with a muzzle flash.
- **Faithful:** the blade-hood (black lames, bronze rim, rune line), the pod behind the right shoulder below the hood, the MK2
  rotary cannon, the bone glaive, the mamba palette and the grey team plates (pauldrons, back band) all match the sheet.
  Departure: the glaive_strike wind-up (F1).
- **Scary, not toy, at 1x:** an armoured hooded serpent with a big gun and a broken silhouette (hood rim, tail, gun). Not a blob.
  It is dark at 1x (N7).
- **Guns at @2x:** the rotary cannon has banded barrels, coil pack and muzzle flash, and the pod's warhead cluster reads
  (rotary_plasma facings 0, 1, 3 and missile_pod facings 0, 1, 3, @2x). They read as real weapons.
- **Defense:** brace plants wide behind the flared hood with the cannon levelled, and holds.
- **Death:** falls back, the cannon is flung and lies to the side, and it holds; see N5.

## Crops and logs (all in /home/claude/vh18/v2/reviews/m8/)
- Logs: viper_heavy-verify.log, viper_heavy-sweep.log, viper_heavy-sweep.json.
- 1x x2 sheets, every frame and every facing, as read: viper_heavy-walk+idle+brace-1x_x2.png, -rotary_plasma-1x_x2.png,
  -glaive_strike-1x_x2.png, -missile_pod-1x_x2.png, -death-1x_x2.png. The singles are also saved: -idle-, -walk-, -brace-,
  -idle+brace-.
- @2x: viper_heavy-glaive_strike-2x+1x_r5r6r7r0_f0-4.png (facings 5-7 frames 0-4, facing 0 frames 2-4, facing 4 frame 3),
  viper_heavy-flagged+r0123-2x.png (death facings 5-7, rotary facing 5, missile facing 4, plus attack, signature, defense and
  death cells in facings 0-3).
- Tools: r8a_tile.py (sheets), r8c_tools.py (stack / montage).

## NOT_EXECUTED
- Contact sheet and preview GIFs not viewed. The glaive's out-in-out turn across frames 0-4 was not seen in motion.
- The builder's crop scratch/s11d_h_glaive_resid_crop.png was not read; I used my own crop of the same cells.
- @2x of idle and walk; @2x of rotary, missile and brace facings 4-7, apart from the flagged cells.
- Eye script (s10_eye.py; that check is for mechs and the Trooper). Palette guard not re-run.
- SUMMARY_r8c.md not written (single unit; the summary is in the final report).
