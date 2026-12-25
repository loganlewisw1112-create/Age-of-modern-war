# viper_shade: M8 RE-REVIEW after r8g REJECT F1 (r8j, two-key; I built none of this): 2026-12-12

**Verdict: ACCEPT with notes.** r8g F1 (grapple launcher + line standing upright over the hood, facings 5-6) is CLOSED. No horn, strut or
single-eye read found in the re-review scope. 0 REJECT findings, 6 notes/rulings below.

Scope: the s12c fix (`board/handoff/s12c.md`, board seq 612; doc `$G/docs/g18/vhessar_v2/viper_shade.md` "s12c fix" + Known weaknesses),
r8g's verdict `reviews/m8/viper_shade.md` (seq 565), ORCH seq 571 (viper_shade.reject1), 365 (ledger.screen_horn_triage), 518 (sweep.gap2).
Sheets read: `$G/docs/g18/vhessar_v2/viper_shade/viper_shade_<set>[@2x].png` (built 06:26-06:31, after the model edit at 06:26:00).
Crop tool: `reviews/m8/r8j_rr/crop.py` (union alpha bbox, NEAREST, grey bg).

## Re-run numbers (mine vs builder)
| Check | r8j | Builder s12c (seq 612, evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY viper_shade PASS checks=201`, exit 0 (`reviews/m8/viper_shade-verify-rr.log`) | PASS 201 exit 0 | yes, `diff` identical |
| sweep `scratch/s12c_sweep.gd` (md5 7825d044...), from $G via `scratch/s12_run.sh`, out `reviews/m8/r8j_rr/`, rc 0, finished 06:42:51 | set frames 50: horn 0, scr_horn 9, strut FAIL 9; upright geo fail frames 0; S12C_GRAP upright_ad_fail_frames 0, ad_entries 37, grap_fail_entries 22 (all death 4-5) (`reviews/m8/viper_shade-sweep-rr.log`, `-sweep-rr.json`) | the same | yes: JSON byte-identical (`cmp` vs `evidence/m8/viper_shade-sweep.json`), log identical (`diff` rc 0) |

From the JSON (`grap`, segments > 2 px, grapple_exfil frames 0-7, all 8 facings): line min 37.8 deg (facing 5 frame 4), hook min 34.6 deg (facing 4
frame 2), launcher min 35.1 deg (facing 5 frame 1); launcher/upper arm max 0.35 m BELOW the arms-down hood top (launcher -0.42). The only
segments < 30 deg are facing 0 `l_upper_arm` 6.7-28.1 deg, 0.35-0.65 m BELOW the hood top (a hanging upper arm; not above the hood; no fail
by the rule). UPX hook claws (part 21) facing 5 frames 2-7: 13 FX "FAIL" lines, 17.8-29.5 deg (log `UPX grapple_exfil[..] row 5 part 21`).

## Findings / rulings
1. **F1 CLOSED (grapple_exfil, facings 4-7, every frame).** Facing 5 frame 1: the hood outline is clean, no launcher or forearm above or beside
   the rim (r8g saw a ~7 px @2x spike there). Facings 5-6 frames 1-7: no upright pole. The line runs as a diagonal: facing 5 frames 3-7 up-right
   at about 35, 36, 40, 45, 50 deg from vertical (my estimates from the x4 crop; sweep 37.8-52), facing 4 up-left about 36 deg+, facing 6 about
   55-60 deg, facing 7 near horizontal. Crops: `reviews/m8/viper_shade-rr-grapple_exfil-1x_x2.png` (all 64 cells),
   `viper_shade-rr-grapple_exfil-2x_r4567.png`, `viper_shade-rr-grapple_exfil-2x_x2_r456_f1-4.png`, `viper_shade-rr-grapple_exfil-2x_x2_r456_f5-7.png`,
   `viper_shade-rr-grapple_exfil-1x_x4_r456_f1-7.png`, `viper_shade-rr-grapple_exfil-2x_x4_r5_f2-7_hook.png`.
2. **Ruling, hook claw spikes facing 5 frames 2-7 (FX, UPX 17.8-29.5 deg): NOT a horn, ACCEPT.** At @2x x4 the hook is a small orange 3-claw
   grapnel (claws 2-4 px @2x) on the far end of the dashed lime line, 0.6-1.5 m above the hood and separated from it by the line. At 1x (x4
   crop, row 5) it is a 1-2 px orange dot ending the line; no claw shows as its own spike. It reads as a hook at the end of a diagonal line.
3. **Note, facing 5 frame 2 (one frame): the hook leaving the launcher sits on the hood's top-right rim** as an orange fork, about 6 px tall @2x,
   2-3 px at 1x (sweep: hook 35.7 deg, 0.18 m above the arms-down hood top; claws UPX 25.9-81.9 deg, 0.06-0.35 m above). At 1x it merges with
   the orange rim lames and is gone next frame (it flies out along the diagonal in frame 3). Not a horn read; ACCEPT note. Crop:
   `viper_shade-rr-grapple_exfil-2x_x4_r5_f2-7_hook.png` (first cell), `viper_shade-rr-grapple_exfil-1x_x4_r456_f1-7.png` row 5 f2.
4. **Note, facing 5 frames 3-7: the line's visible start is the hood's top-right rim** (the launcher is hidden by the body from behind), so a
   single still frame shows a slanted rod leaving the hood. At 35-52 deg, dashed lime with a hook end, and growing frame to frame, I rule it a
   grapple line, not a horn. ACCEPT note. Same crops as item 1.
5. **Ruling, new strut flags (launcher forearm, facings 1-2): blade_flurry 1, 2, 5 and shadow_strike 0-5 = NOT an extra leg, ACCEPT.** At @2x x3
   the left forearm + launcher sits inside the body silhouette at chest/hip height (blade_flurry facing 1 frame 5: forearm diagonal from shoulder
   to hip; shadow_strike facing 1 frames 0-1: the lime-glow block at hip level). Nothing leaves the silhouette toward the feet line. The faint
   dithered dark column right of the legs in facing 1 is present in idle facing 1 frame 0 too (not flagged, not changed by s12c): it is not the
   forearm. Small note: a detached 1 px @2x dark speck below the body in shadow_strike facing 1 frames 2-3. Crops:
   `viper_shade-rr-blade_flurry-2x_x3_r12.png`, `viper_shade-rr-shadow_strike-2x_x3_r12_f0-5.png`, `viper_shade-rr-strut_r12-2x_x5_lowright.png`.
6. **Ruling, death 4-5 GRAP entries: no horn read, ACCEPT.** Facings 5-6 frames 4-5: the shape above the body is the head (broad green
   scale-textured snout seen from below, red mouth line in facing 6) with a 1 px @2x dark tip at its apex (part of the head outline, under 1 px at
   1x); the launcher arm is held out level at chest height (death[4] facing 6 launcher 12.3 deg is a 2.8 px piece at the arm end, beside the body,
   not over the head). Facing 2 frames 4-5: arm out left, nothing above the head. Tool note: death[5] `above_ad` = 102040816 m is a sentinel (no
   hood-top points), as the builder's doc says. Crops: `viper_shade-rr-death-2x_x1.5_r0-7_f3-5.png`, `viper_shade-rr-death-2x_x4_r562_f45_top.png`.
7. **Ruling, r8g item 4 (grapple_exfil frame 3 facing 1 hook strut), carried over: closed.** Sweep strut FAIL 0 in grapple_exfil. Facing 1
   frames 3-7 at @2x x2: the line goes down-left from the mouth, the hook ends left of the body at knee-to-feet height in frames 6-7, about 0.8 m
   from the feet. It reads as a dashed line with a hook, not a leg. Note: a detached 2x2 px dark speck right of the hip in facing 1 frames 5-7.
   Lime 1 px glints float 10-20 px @2x above the head in facings 0-2 frames 5-7 (detached FX glints, not horns). Crop:
   `viper_shade-rr-grapple_exfil-2x_x2_r012_f3-7.png`, `viper_shade-rr-grapple_exfil-2x_r0123.png`.
8. **Minor, builder prose vs evidence:** the handoff and doc say "line >= 38.0, hook >= 35.0 deg"; the JSON gives line 37.8 (facing 5 frame 4) and
   hook 34.6 (facing 4 frame 2); s12c's own seq 607 status had 37.8 / 34.6. Rounding in the prose only; both clear the 30 deg bar.

## What I looked for / found
- Horn: none (items 1-4, 6). Strut / extra leg: none (items 5, 7). Single eye: not applicable (Viper); none seen in the crops above.
- Faithful: same launcher, line, hook and claws; the concept text's "fired forward at a shallow angle" now holds in the side facings (2, 3, 6, 7).

## NOT_EXECUTED
- Sets other than grapple_exfil, blade_flurry/shadow_strike facings 1-2 and death frames 3-5: not re-read. All sheets were rebuilt by s12c (06:26-06:31);
  s12c reports sets() changed for grapple_exfil only and the lib add-only. I did not pixel-diff the other sheets against pre-s12c copies.
- needle_shot facing 5 tick: r8g ruling stands; not re-read. shadow_strike/blade_flurry facings 0 and 3-7 @2x: not read here.
- Preview GIFs, contact sheet, palette guard, team-mask counts: not run or viewed (verify PASS covers team colour).
- Budget: by the brief's estimate (calls x4k + images x15k) I passed the 55% line during the image reads; see `board/handoff/r8j.md`.
