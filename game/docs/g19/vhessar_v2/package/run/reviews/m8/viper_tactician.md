# viper_tactician (Viper Tactician): M8 FIRST review (r8f, two-key; I built none of it) - 2026-12-11

**Verdict: REJECT** (1 REJECT finding, F1: in the front view the tail stands upright beside and above the blade-hood
in grenade_lunge and blade_strike. Geometry above the hood, so by the ledger rule (seq 365) it must be fixed; builder
fix by pose, not an owner question. Coverage is PARTIAL (budget hand-off, see NOT_EXECUTED); the re-review must finish it.)

Inputs: concept `sheets/viper_tactician_m8_concept.png`, doc `$G/docs/g18/vhessar_v2/viper_tactician.md`, model
`$G/tools/art/g18_vh2_viper_tactician.gd` (mtime 14:20; sheets 14:32-14:36), board seq 481 (s11f done), 340, 365.

## Re-run numbers (mine vs builder)
| Check | r8f | Builder s11f (seq 481, evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY viper_tactician PASS checks=179` (reviews/m8/viper_tactician-verify.log) | PASS 179 | yes, log identical |
| sweep `scratch/s11c_sweep.gd` from $G, rc 0, 25 s | 42 set frames: horn3D 0, screen-horn 3 (carbine_burst[2],[4] r5 part 19 +0.30 m; blade_strike[3] r7 part 20 +0.15 m), strut FAIL 8 (walk[6] r1; blade_strike[2] r1-2, [3] r1-3; cover[0] r0-2, [1..3] r0-1; death[1] r0-1); 47 incl. poses: scr 6, horn 1 (0.034 m), strut FAIL 12, warn 14 (reviews/m8/viper_tactician-sweep.log/.json) | the same | yes, JSON byte-identical (cmp), log identical |

## Findings
1. **REJECT: horn read, the tail stands upright beside the hood in the front view.**
   - Where: `viper_tactician_grenade_lunge.png` facing 0 frames 1-6 (strongest 2-4); `viper_tactician_blade_strike.png`
     facing 0 frame 3.
   - What: seen from the front the banded tail rises from behind the body at the LEFT rim of the blade-hood as a near
     vertical striped column with a hooked tip, standing about one hood-height above the hood top (1x x3 cells: tail
     tip ~1.3x hood height above the rim). At 1x it is one upright spike growing out beside the head for ~0.67 s of the
     signature in the main front facing. The same shape class r8c rejected on the Heavy (F1: single upright pole on the
     hood's left rim). It is outside the 0.35 m head column, so the sweep (screen-horn 0 in these frames) does not see it.
     This is the side effect of the s11f fix (`tail` -2.0, "the tail sways aside"): aside in facing 1 = up in facing 0.
   - Not faithful either: the approved GRENADE LUNGE panel (3) and BLADE STRIKE panel (2) carry the tail low and
     horizontal behind the body.
   - Fix (builder, pose): keep the tail low/back as in the panels (e.g. lower the tail pitch rather than swinging it
     sideways) so that in facings 0-1 no tail point is above the hood-top line; then re-run the sweep AND look at facing
     0 and 1 cells at 1x. Suggest ORCH add a tail/any-part above-hood-top check outside the head column (sweep.gap-type).
   - Crops: `reviews/m8/viper_tactician-tail_r0r1-2x+concept.png` (rows 1-2 @2x grenade facings 0-1 frames 1-6; blade
     facings 0-1 frames 2-4; 1x x3 grenade facing 0 frames 2-4; concept strips), `reviews/m8/viper_tactician-carbine+blade+grenade-1x_x2.png`.
2. **Note (tail, facing 1): grenade_lunge frames 2-4 and blade_strike frame 3** the tail runs diagonally up-right
   over the hood's right rim at about 45 deg, tip above the hood top. Diagonal, banded, reads as a tail; by r8c's angle
   practice (>45-50 deg = held out diagonally) not a horn on its own. Re-check after F1. Same crops, row 2.
3. **Ruling: FX screen-horn carbine_burst frames 2 and 4, facing 5 = NOT a horn, ACCEPT.** A thin dashed glowing bolt
   streak rising diagonally up-right from the muzzle beside the hood; single, projectile, two non-consecutive frames
   (0.1 s each). Crops: `reviews/m8/viper_tactician-flagged-2x+heavy_tail_strip.png` (row 1, cells 2-3), 1x x2 sheet facing 5.
4. **Ruling: FX screen-horn blade_strike frame 3, facing 7 = NOT a horn, ACCEPT.** The venom swing trail is a flat green
   arc at hood level at the right of the head; not upright, not geometry. Crop: flagged montage row 2, last cell.
5. **Ruling: the 8 strut-FAIL frames = NOT strut/extra-leg reads, ACCEPT with one note.** @2x of every flagged cell
   (flagged montage rows 1-4): walk 6 facing 1, the carbine a short dark bar held across the body, ends at shin height;
   blade_strike 2-3 facings 1-3, the forearm blade level in the slash with the flat swing ring round it, reads as a
   strike; cover 0-3 facings 0-2, the levelled carbine seen end-on inside the kneeling silhouette below the hood.
   Note: death frame 1 facings 0-1 the carbine hangs from the hand to near the ground line (0.03-0.09 m, sweep) as a
   thin dark bar, one frame (0.125 s) of a stagger: weak, not a leg read. I agree with s11's "overlaps the body silhouette"
   except death 1, where it does stick out below the body.
6. **Note (team colour, 1x):** min team-mask px per facing: blade_strike 13/4/2/20/45/61/52/27, grenade_lunge
   21/5/7/27/..., death facing 2 = 6. Facings 1-2 of the attacks are thin (claw/arm over the pauldron); the verifier
   only checks idle 0 and move, so it passes. (`r8f_tools.team`.)
7. **Note (faithful):** body, armoured blade-hood (bronze rim, rune line, lames flat, no horns on the head), carbine,
   forearm blade, grenade rig, palette and team plates match the sheet. ORCH defaults: carbine at high ready one-handed
   (panels 2-3 hang it): an angle change, accepted. The carbine is small/dark at @2x (doc-declared).

## What I looked for / found (sets seen)
- carbine_burst, blade_strike, grenade_lunge: every frame, every facing, 1x x2 (downscaled 0.74 by the montage, i.e. ~1.5x).
  Horn: F1 (tail), FX rulings 3-4; nothing on the head itself. Wind-ups: carbine shoulder + hood flare frames 0-1,
  blade cock frame 1, grenade coil frames 1-3: visible at 1x. Strut: see 5.
- @2x: every flagged cell + grenade/blade facings 0-1.

## NOT_EXECUTED (hand-off, budget)
- idle, walk, cover, death 1x x2 sheets NOT read (montage built: `reviews/m8/viper_tactician-idle+walk+cover+death-1x_x2.png`);
  only their flagged cells were seen at @2x.
- @2x head-window crops facings 0-7 of carbine/blade/grenade/cover/death not made/read.
- Builder FX crops `scratch/s11f_t_fx_carbine_r5_f24.png`, `s11f_t_fx_blade_r7_f3.png` not read (own crops used).
- Contact sheet, preview GIFs, palette guard, eye script not run/viewed. Blade_strike facing 0 frame 1: a dark shape at
  the hood's top-left at 1x (carbine at high ready?) seen only in the downscaled montage: re-check.
