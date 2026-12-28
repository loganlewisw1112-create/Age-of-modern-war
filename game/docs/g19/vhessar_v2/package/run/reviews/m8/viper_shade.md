# viper_shade (Viper Shade): M8 FIRST review (r8g, two-key; I built none of it) - 2026-12-12

**Verdict: REJECT** (1 REJECT finding, F1: in grapple_exfil, seen from behind (facings 5 and 6), the raised left forearm +
grapple launcher stands as an upright spike at the hood's left rim and the grapple line carries on straight up out of
it with the 3-claw hook on top: one tall antenna over the hood for frames 1-7 (0.8 s). Coverage is PARTIAL: I stopped at
the 55% budget line; see NOT_EXECUTED and `board/handoff/r8g.md`.)

Inputs: concept `sheets/viper_shade_m8_concept.png`; doc `$G/docs/g18/vhessar_v2/viper_shade.md`; builder handoff
`board/handoff/s12.md`; board seq 340 (sweep.gap), 365 (ledger.screen_horn_triage), 518 (sweep.gap2), 554/555 (s12 done /
handoff); model `$G/tools/art/g18_vh2_viper_shade.gd` (mtime 04:19:42; sheets 04:20-04:26); lib md5 = `scratch/s12_pre` copy
(871840882ea5...).

## Re-run numbers (mine vs builder)
| Check | r8g | Builder s12 (seq 554, evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY viper_shade PASS checks=201`, exit 0 (`reviews/m8/viper_shade-verify.log`) | PASS 201 | yes, `diff` identical |
| sweep `scratch/s12_sweep.gd` from $G (`-- reviews/m8/r8g viper_shade`), rc 0, 04:40:30-04:41:53 | 50 set frames: horn3D 0, screen-horn 9, strut FAIL 1; upright geo fail frames 0 (geo entries 5, all concept poses; fx entries 200); 56 incl. poses: scr 12, strut FAIL 6, warn 104 (`reviews/m8/viper_shade-sweep.log`, `-sweep.json`) | the same | yes, JSON byte-identical (`cmp` vs `evidence/m8/viper_shade-sweep.json`), log lines identical |

The sweep's own FX upright lines (UPX, informational because FX are exempt) put numbers on F1: grapple_exfil[2..7]
facing 5 the line/hook (parts 20-22) stands 0.6-8.1 deg from screen-vertical, up to 2.37 m above the hood-top line;
facing 6 20-30 deg (all "FAIL" by the seq 518 30-deg bar if it were geometry), facings 4 and 7 34-64 deg
("blob_or_slant"). Source: `reviews/m8/viper_shade-sweep.log`, lines `UPX grapple_exfil[2..7] row 5/6`.

## Findings
1. **REJECT: horn/antenna read, grapple_exfil facings 5 and 6, frames 1-7 (strongest facing 5 frames 3-7).**
   - What, facing 5: frame 1 (wind-up, line not fired yet) the raised left forearm with the launcher (green, lime glow
     strip, dark pointed tip) stands vertical at the hood's LEFT rim, its tip about 7 px @2x (~0.35 m) above the hood
     outline (idle facing 5 shows only the 2 px outline there). Frame 2 the hook leaves straight up from its tip. Frames 3-7
     the dashed lime line rises dead vertical from the same spike, with the orange 3-claw hook as a cross-bar on top, as
     tall as 1-1.5 hood heights. At 1x (x2 sheet, row 5) it is one thin upright pole growing out of the top of the hood:
     an antenna/horn read, in a back facing, for 0.7 s. Facing 6: the same spike at the hood's top-left in frame 1, then
     the line at 20-30 deg from vertical from the shoulder past the hood (frames 2-7): upright by the seq 518 measure.
   - Why REJECT: the owner standard (a weapon, tail or line standing upright near or above the blade-hood in any facing);
     the frame-1 spike is GEOMETRY (left forearm + launcher), which by the ledger rule (seq 365) must be fixed, not judged;
     it is the same shape class as Heavy F1 (single upright pole on the hood's left rim).
   - Sweep miss: grapple_exfil[1] reports `UPRIGHT geo fail 0 (entries 0)` and [2..7] list no launcher/forearm entries,
     so the sweep does not see this spike (the s12 segments add pistol, blades and the flying hook, not the launcher), or
     its hood-top line sits above the visible rim. ORCH: worth a `sweep.gap`-type note.
   - Fix (builder; the builder's own proposal is NOT enough on its own): (a) keep the launcher forearm out of the head
     column from behind: fire with the arm held out-sideways/lower so no arm or launcher point stands above the hood rim
     in facings 4-6 in any frame; (b) the line: rotating the anchor ~20 deg will not clear it. The sweep shows a 45 deg
     offset (facing 6) still gives only 20-30 deg from vertical, so a 20 deg offset leaves the nearest facing at roughly
     10-15 deg. Set the plan direction midway between facings (22.5 deg) AND lower the anchor (the concept text says
     "fired forward at a shallow angle"), then prove it: UPX for parts 20-22 must show no angle < 30 deg above the hood
     top within 1.0 m of the head column in ANY facing, and a reviewer looks at facings 4-7 @2x. If no anchor passes (a line
     going away from the camera always climbs the screen), ORCH chooses between a shorter drawn line or an owner
     exception. That is an ORCH call; I am not putting it to the owner.
   - Crops: `reviews/m8/viper_shade-r8g-grapple_exfil-1x_x2.png` (rows 5-6), `reviews/m8/viper_shade-r8g-grapple_exfil-2x_r4567_f2-7.png`,
     `reviews/m8/viper_shade-r8g-head_r5r6-2x_x3.png` (rows 1-2), `reviews/m8/viper_shade-r8g-hoodtop_r5r6-2x_x5.png`
     (idle facing 5 frame 0 vs grapple facing 5 frame 1 vs facing 6 frame 1; facing 5 frame 6; facing 6 frame 6).
     A 1x x4 strip, `reviews/m8/viper_shade-r8g-grapple_exfil-1x_x4_r56_f2-7.png`, was made but not read.
2. **Ruling: needle_shot frames 2-4 facing 5, the needle tick above the hood = NOT a horn, ACCEPT.** At @2x it is a 1 px wide
   lime dash of 3-5 px, detached from the hood by 2-8 px of empty space (frame 3 the furthest), moving up the screen
   frame by frame, with a 1-2 px flash fleck on the hood top in frames 2 and 4. At 1x x2 it is a single dot. It is a
   projectile, single, not paired, FX only (sweep: scr_horn rows 1, UPRIGHT geo 0, fx 4-7). I ruled the same way on the
   Tactician carbine bolt (r8f F3). Crops: `reviews/m8/viper_shade-r8g-head_r5r6-2x_x3.png` row 3,
   `reviews/m8/viper_shade-r8g-hoodtop_r5r6-2x_x5.png` last cell, `reviews/m8/viper_shade-r8g-needle_shot-1x_x2.png` row 5.
3. **Ruling: shadow_strike reverse grip vs the approved forward-grip X kill: faithfulness ACCEPT, with a note.** The
   approved sheet's own design text (WQ2 block) specifies "blades in a REVERSE GRIP along the forearms". The forward grip
   appears only in panel 3's pose, and at panel size that blade reads as one lime blade forward under the jaw, not a clear
   X. The builder's reason (forward grip put the blades 0.54 m below the ground line in facings 0-2; raised, they stood
   over the hood in facings 4-6) is the right trade under the strut/horn bar. Note: in the kill frames (3-5, facings 0-3,
   @2x x2) no X of blades reads. The climax reads as a lunge with jaws wide, shimmer streaks and burst. The design's "X
   kill" is weak at 1x and @2x. This is minor; it is in the doc's Known weaknesses. Crop:
   `reviews/m8/viper_shade-r8g-shadow_strike-2x_x2_r0123_f345+concept3.png`.
4. **Strut FAIL grapple_exfil frame 3 facing 1 (hook in flight, 0.47 m above the ground line): NOT ruled, NOT_EXECUTED.**
   In the 1x x2 sheet (row 1, frame 3) I see no shape at the feet line. A @2x crop exists
   (`reviews/m8/viper_shade-r8g-grapple_exfil-2x_r0123_f1-7.png`) but I did not read it (budget). The re-review must rule on it.
5. **Ruling: death facing 5 frames 2-5 (and 6 frames 2-3), green cone above the hood = the head, NOT a horn.** At @2x x2 it is
   the scaled head/snout seen from below as the body falls back. It is single, broad and scale-textured, and the jaws
   show in facings 4 and 6. Note (death read): in facings 0-2 frames 4-5 the back-fall projects as an upright figure with
   the arms out level (pistol and blade held out flat), more a spread-eagle "standing" silhouette than a body lying flat.
   It ends still. Minor. Crops: `reviews/m8/viper_shade-r8g-death-2x_x2_r0156_f2-5.png`, `reviews/m8/viper_shade-r8g-death-1x_x2.png`.
6. **Note, doc vs evidence:** the doc and handoff put the grapple screen-horn at "facing 6 (sweep) and facing 5 (crop)". The sweep's
   UPX lines show facing 5 is the more upright one (0.6-8 deg vs 20-30 deg). Both are covered by F1.
7. **Observed, no finding (1x x2, every frame, every facing): idle, sneak, needle_shot, blade_flurry, shadow_strike, evade.**
   Nothing stands above the hood except FX: shimmer glints (detached 1 px dots) over the hood in shadow_strike facing 2
   frames 1-4 and facing 7 frame 1, and the venom swing arcs in blade_flurry facings 4-5 frames 2-3, which curve round the
   hood at hood level. The tail is low in every facing. No weapon reaches the feet line. The cloak shimmer reads in evade and
   shadow_strike. The team band shows as the grey mask band in facings 3-7; in facings 0-2 it is mostly hidden at 1x. I did
   not count it (verify PASS includes the team colour check).

## What I looked for / found
- Horn: F1 (grapple launcher + line, facings 5-6). FX rulings 2 and 5. Nothing on the head itself in any set I read.
- Strut: no geometry at the feet line in the 1x x2 sheets. The flagged hook frame is not ruled (item 4).
- Faithful: blade-hood, slim cloaked body, pistol, twin bone blades, launcher and palette match the sheet. The X kill is weak (item 3).
- Scary, not toy at 1x: slim, cloaked, broken silhouette (lames, cloak strips, blades); dark mamba palette as on the sheet.
  The unit is small at 1x (about 56 x 44 px incl. tail).

## NOT_EXECUTED (hand-off at the 55% budget line)
- Strut ruling on grapple_exfil 3 facing 1. Crop made, not read: `reviews/m8/viper_shade-r8g-grapple_exfil-2x_r0123_f1-7.png`.
- blade_flurry @2x facings 0-7. Crop made, not read: `reviews/m8/viper_shade-r8g-blade_flurry-2x_r0-7.png`.
- needle_shot @2x facings 4-6. Made, not read: `reviews/m8/viper_shade-r8g-needle_shot-2x_r456_f1-5.png` (facing 5 seen in the head crops).
- @2x of evade, sneak, idle, and of shadow_strike facings 4-7; facings 0-3 @2x was read for shadow_strike frames 3-5 only
  (`reviews/m8/viper_shade-r8g-shadow_strike-2x_r0123_f1-7.png` read at reduced size).
- Builder crops `scratch/s12_*_r0-7.png` and `scratch/s12_comp_risk.png` not read (own crops used). Contact sheet, preview
  GIFs, palette guard and team-mask pixel counts not run or viewed.
- Pixel probe for F1 (`hood_top` vs `top_dark_geo`) is heuristic only (it mistakes the orange hook for the hood in frames
  3-7). The ~0.35 m figure is from frame 1 against the idle baseline; the read is from the crops.
