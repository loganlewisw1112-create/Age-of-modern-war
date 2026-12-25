# viper_heavy (Viper Heavy): M8 RE-REVIEW after REJECT (r8f, two-key; I built none of it) - 2026-12-11

**Verdict: ACCEPT with notes** (0 REJECT. r8c F1 (upright glaive spike over the hood, back views) and F2 (cannon + glaive
framing the hood) are gone in every facing and frame I looked at. 6 notes.)

Inputs: first verdict `reviews/m8/viper_heavy.md` (r8c), board seq 412/414 (reject), 471 (s11f done), 340 (sweep.gap),
365 (ledger.screen_horn_triage); concept `sheets/viper_heavy_m8_concept.png`; doc `$G/docs/g18/vhessar_v2/viper_heavy.md`;
model `$G/tools/art/g18_vh2_viper_heavy.gd` (mtime 14:11; sheets 14:11-14:16).

## Re-run numbers (mine vs builder)
| Check | r8f | Builder s11f (seq 471, evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY viper_heavy PASS checks=179` (reviews/m8/viper_heavy-rr-verify.log) | PASS checks=179 | yes, log identical (diff) |
| sweep `scratch/s11c_sweep.gd` from $G, rc 0, 25 s | 42 set frames: horn3D 0, screen-horn 0, strut FAIL 0; 47 incl. concept poses: scr_horn 5, horn 1 (pose:missile_pod 0.662 m), strut FAIL 5, warn 50 (reviews/m8/viper_heavy-rr-sweep.log, -rr-sweep.json) | the same | yes, JSON byte-identical (cmp), log identical |

Against r8c's run (pre-fix JSON `reviews/m8/viper_heavy-sweep.json`): 43 of 47 frame entries equal, changed entries are
glaive_strike[2..5] only (entries with no hits compare equal even if the pose moved, so this is weak evidence).
Stronger: `diff scratch/s11f_heavy_pre.gd tools/art/g18_vh2_viper_heavy.gd` changes only glaive_strike frames 0-5 and adds
the `gdir` key (no-op unless a set passes it); and r8c's own 1x tiles re-made with `r8a_tile.py` from today's sheets are
pixel-identical for idle, walk, rotary_plasma, missile_pod, brace, death (only glaive_strike differs; copy of the tool and
outputs in `reviews/m8/r8f_rr/`). So the six unchanged sets are the exact pixels r8c reviewed.

## Findings
1. **F1 resolved (horn read, glaive_strike): no glaive point stands above the hood in any facing 0-7, frames 0-5.**
   - 1x x2 (every frame, every facing) and @2x (every frame, every facing): in the back views (facings 4-6) the glaive is a
     level pale bar across the back at chest height in frames 0-4; facing 7 frames 0-4 it is level behind/beside the body;
     in facings 0-3 it is a level dark stroke pointing out to the side. Nothing rises out of the hood crown or the back of
     the head, in any of r8c's F1 cells (facing 6 f0/1/2/4, facing 5 f2, facing 7 f0/1/3/4).
   - Builder numbers I did not re-run: `scratch/s11f_p5.log` (highest glaive point >= 0.15 m below the hood-top line,
     >= 0.17 m in facings 4-7). My sweep re-run agrees: screen-horn 0 under the seq 340 rule.
   - Crops: `reviews/m8/viper_heavy-rr-glaive_strike-1x_x2+r567f3_cells.png`, `reviews/m8/viper_heavy-rr-glaive_strike-2x_r01234567.png`.
2. **F2 resolved (cannon + glaive framing the hood, facing 5):** the one-handed cannon is now low across the body, muzzle
   left. In facings 5-6 no upright tube stands beside the hood in any frame; nothing pairs with the glaive. Same crops.
3. **Faithfulness: the sweep runs round the right (back-right -> right -> front-right), the approved GLAIVE STRIKE panel
   sweeps forward-left. ACCEPTABLE (note).** What the panel defines is a bone glaive held level in a flat sweep with a
   flat venom ring round the body at waist/chest height. The sprite keeps all of that: level glaive, flat green ring
   (frames 2-3, all facings), hood flared, jaws open. The side the blade travels on is not readable as a design change
   at 1x; the cost is that the impact lands 45 deg right of forward instead of dead ahead (facings 0 and 2 show the
   glaive pointing out right at frame 3-4). The builder's reason (forward or left either rose over the hood seen from
   behind or hit the ground line seen from the front; `s11f_p2.log`, `s11f_p3.log`) matches r8c's own F1 analysis.
   Owner-visible departure, minor; listed in the doc's Known weaknesses. Concept: `sheets/viper_heavy_m8_concept.png`
   panel 2.
4. **Ruling: facing 5 frame 3 green tick at the hood rim = NOT a horn, ACCEPT.** At 1x x4 and @2x x2 it is a 2-3 px lime
   mark at the hood rim from the impact burst (K.FX), one frame (0.1 s at 10 fps), glowing, not geometry, not paired,
   the same colour as the hood's own rune line, and it does not stand up out of the hood outline. Facing 6 frame 3 shows
   the same burst lower, at the right of the body. Crop: `reviews/m8/viper_heavy-rr-glaive_strike-1x_x2+r567f3_cells.png`
   (right column, rows 5-7).
5. **Note (1x read of the new wind-up):** from behind (facings 4-6, frames 0-4) the level glaive reads at 1x as a light
   grey horizontal band across the back, more like a sash than a bone glaive; the cock (frames 0-1) is weak at 1x, the
   swing ring (2-3) reads. Facing 7 frames 3-4: short tan stroke right of the snout pointing down (builder-declared),
   below the head: not a horn. Facings 3-4 frames 0-2: a dark stroke pointing down-left from the body (cannon held low /
   glaive), ending at hip height, well above the feet line: not a strut (sweep strut FAIL 0; builder notes cannon WARN
   frame 3 facing 2).
6. **Note (team colour):** min team-mask px per facing at 1x (non-zero mask px, my count; `r8f_tools.team`):
   glaive_strike 22/8/11/22/51/61/56/31 (r8c had 6 at facing 1, 4 at facing 2: better now); death 9/6/9/13/46/51/47/19
   (facing 1 still 6, r8c N3 stands); other sets >= 18.
7. **Unchanged sets (pixel-identical to r8c's):** new @2x look above the hood for facings 0-7 of rotary_plasma,
   missile_pod and brace, and death @2x facings 0-7 (r8c did facings 0-3 only). Above the hood there is only FX (rotary
   facing 5 frames 2-4 and facing 4 frames 2-4 bolt streaks; missile_pod facing 3 frames 3-4 missiles, facing 4-5
   frames 5-6 venom blasts), as r8c ruled; and the green-banded tail tip at about hood-top height beside/behind the hood
   in facings 0-2 (idle, rotary, brace, missile_pod): separate from the head, single, banded: not a horn (as r8c).
   Death: r8c R3 (head end-on, facing 5 frames 3-5) confirmed; cannon lies to the side in facings 1-3 frames 3-5.
   Crops: `reviews/m8/viper_heavy-rr-rotary+missile+brace+death-2x_r01234567_head.png` (the rotary/missile/brace
   windows show only the band above the hood top), `reviews/m8/viper_tactician-flagged-2x+heavy_tail_strip.png`
   (bottom two rows: Heavy facings 0-2 with context).
8. r8c notes N4 (doc strut warn count: doc now says 50 = JSON), N5, N6, N7 carry over unchanged (same pixels).

## What I looked for / found
- Horn: glaive_strike every frame/facing at 1x x2 and @2x: none (F1, F2 gone). Other sets: FX and tail tip only (item 7).
- Strut: glaive_strike 1x/@2x: no weapon reaches the feet line; sweep strut FAIL 0.
- Faithful: blade-hood, pod, MK2 cannon, bone glaive, palette as the sheet; glaive sweep side differs (item 3).
- Scary, not toy at 1x: unchanged from r8c (armoured hooded serpent, broken silhouette; dark, N7).

## NOT_EXECUTED
- Builder crops `scratch/s11f_h_glaive_r4567.png`, `r0123.png`, `r567_f0-4_x2.png` not read; my own crops of the same cells used.
- Builder probe `scratch/s11f_probe.gd` / `s11f_p5.log` not re-run (numbers quoted from the doc).
- Re-view of idle / walk / rotary / missile / brace / death 1x x2 sheets: not re-read (budget); they are pixel-identical to
  the tiles r8c read (proof above). Preview GIFs and contact sheet not viewed. Palette guard not re-run.
