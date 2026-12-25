# viper_marksman (Viper Marksman): M8 FIRST full review (r8m, two-key; I built none of it) - 2026-12-12

**Verdict: REJECT** (1 REJECT finding: cloak_crouch facing 0 frames 1-3 (frame 3 is the HELD defense frame), the rifle stock is a
thin dark stroke under the body that ends below the feet line = strut / extra-leg read at 1x. Every other flagged item ruled
ACCEPT as not-a-defect; 7 notes.)

Inputs: handoffs `board/handoff/s11e.md`, `s11h.md`; doc `$G/docs/g18/vhessar_v2/viper_marksman.md` (s11b, s11e, s11h + s11j sections,
Flagged, Known weaknesses); board seq 365 (ledger.screen_horn_triage), 518 (sweep.gap2); concept `sheets/viper_marksman_m8_concept.png`
(read); model `$G/tools/art/g18_vh2_viper_marksman.gd` mtime 06:44:58, sheets built 06:46:53-06:52:41 (after the model).
Crop tool: `reviews/m8/r8m_rr/crop.py` (union alpha bbox per set, NEAREST, grey bg).

## Re-run numbers (mine vs builder)
| Check | r8m | Builder s11j (evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY viper_marksman PASS checks=179`, exit 0 (`reviews/m8/viper_marksman-verify-rr.log`) | PASS 179 exit 0 | yes, `diff` identical |
| sweep `scratch/s11g_sweep.gd` (md5 64dded90...), from $G via `scratch/s11h_run.sh` exactly as `scratch/s11j_pipe.sh`, out `reviews/m8/r8m_rr/`, rc 0, 07:03:13-07:04:20, 0 SCRIPT ERROR | set frames 42: horn 0, scr_horn 4, strut FAIL 8; S11G_UPRIGHT upright_geo_fail_frames 0, geo_entries 29, fx_entries 35; all 47 incl. concept poses: scr_horn 7, strut_fail_frames 13, warn 28; yaw EQV 0.0000 m (`reviews/m8/viper_marksman-sweep-rr.log`, `-sweep-rr.json`) | the same | yes: JSON byte-identical (`cmp` vs `evidence/m8/viper_marksman-sweep.json`), log identical (`diff`) |

## Frames looked at
- 1x enlarged x2, every frame of every facing: `reviews/m8/viper_marksman-rr-idle+walk-1x_x2.png`, `-rr-rail_shot-1x_x2.png`,
  `-rr-overwatch_shot-1x_x2.png`, and left halves of `-rr-blade_strike-1x_x2+2x_r0-7.png`, `-rr-cloak_crouch-1x_x2+2x_r0-7.png`,
  `-rr-death-1x_x2+2x_r0-7.png`.
- @2x facings 0-7, every frame: right halves of the three combined files above, `-rr-rail_shot-2x_r0-7.png`, `-rr-overwatch_shot-2x_r0-7.png`.
- Ruling zoom (@2x x2 / x1): `reviews/m8/viper_marksman-rr-rulings-2x_x2.png` (blade r4 f0/1/4/5, r7 f2/3, r0 f1, r2 f2/3; crouch r0 f1-3;
  idle/death r6 f0, blade r6 f5; death r0 f4/5, r7 f5; rail r5 f3/4; overwatch r5 f4/5/7). Pixel maps (text, in my run log only):
  blade_strike/idle @2x facing 4, cloak_crouch 1x facing 0 frames 1 and 3.

## Findings
1. **REJECT - strut / extra-leg read, cloak_crouch facing 0 frames 1-3 (frame 3 held: `hold_last` true in the manifest).**
   Crouched, the one-handed rifle crosses the front of the body as a steep diagonal and its stock end (toward the camera) sticks out
   UNDER the body. 1x pixel map, cell pivot/ground line y 66: frame 3 a 2-3 px dark stroke leaves the body mass at y ~66 and runs
   down-left to y 76 (x 67-68), i.e. ~10 px (~1 m) below the feet line; frame 1 the stub ends at y 71. At 1x x2 it reads as a thin
   third leg / prop under the crouched body, and in frame 3 it is on screen for the whole defense state. At @2x x2 a bronze butt is
   visible, so it reads as a rifle only when zoomed. This is the brief's strut definition (pointing at the camera, landing at/below
   the feet line); the sweep strut test passes only because it tests grip->muzzle, not the stock (builder doc, s11e residue (2)).
   Approved panel 4 does show the rifle diagonal to the ground in front, but there it is a thick, detailed rifle ending AT the ground
   beside the feet; the sprite's end goes ~1 m past the feet line as a thin stroke. The builders' cd probes (`scratch/s11h_p1e.log`)
   only varied the direction; untested by them (suggestion only): a pose for frames 1-3 where the rifle lies on the ground beside the
   crouch, or is pulled back under the cloak, or a stock-inclusive strut test. Crops: `reviews/m8/viper_marksman-rr-cloak_crouch-1x_x2+2x_r0-7.png`
   (row 0, frames 1-3), `-rr-rulings-2x_x2.png` (row 2, right three tiles).
2. **Ruling: overwatch_shot frames 0-7, facings 0-2, rifle strut FAIL (8 frames) = ACCEPT, not a defect.** In every one of the 24 cells
   (1x x2 and @2x) the level rifle runs from the shoulder to the stone block and ends ON the block; the block sits between the barrel
   end and the ground, so the read is "rifle on its bipod on a rock", not a leg. Matches approved panel 3 (kneels, bipod on a stone
   block, level rifle). Builder crop `scratch/s11j_m_over_strut_r012.png` NOT read; my crops `-rr-overwatch_shot-1x_x2.png` /
   `-2x_r0-7.png` rows 0-2 used. Frame 7 facing 5: the block is low (s11h rock_hz fix confirmed visually; no screen-horn hit in the JSON).
3. **Ruling: blade_strike 2-3 reverse-grip blade = ACCEPT with note (faithfulness).** Panel 2 shows the bone blade drawn forward with a
   flat venom ring, hood flared, jaws open. The sprite (facings 0-7, frames 2-3) keeps the flat lime ring at waist/chest height, flared
   hood, open jaws, rifle low across the body; the blade itself is not visible at 1x or @2x (lies along the forearm), so the slash read
   comes from the trail only. Minor owner-visible departure; declared in the doc. Crop: `-rr-rulings-2x_x2.png` row 2 tiles 2-3.
4. **Ruling: blade_strike facing 4 frames 0-1, slanted drawn blade up-left at the shoulder = ACCEPT, not a horn.** @2x pixel map: frame 0
   the blade tip is at y 72 vs hood top y 67 (5 px = 0.25 m BELOW the hood top), ~37 deg from vertical, ~10 px left of the hood outline
   with a 1 px gap; frame 1 tip y 75 vs hood top y 68 (8 px below), ~45 deg. Single, slanted outward, below the hood top. Same facing:
   the two-hand carry muzzle (idle 0, blade 5, rail 0/5, crouch 0, death 0) tip y 67 vs hood top y 63 (4 px below), ~43 deg, visibly a
   rifle (6-8 px wide @2x). Note for the owner: it is the one stub near the hood in a back view. Crop: `-rr-rulings-2x_x2.png` row 1.
5. **Ruling: the 4 FX screen-horn frames (rail_shot 3-4 and overwatch_shot 4-5, facing 5) = ACCEPT, not a horn.** Each is a thin dotted
   lime beam with a pronged muzzle glyph at the far end, rising up-right from behind the hood at ~20-30 deg from vertical and running
   about twice the hood height past it; 2 frames per set (0.22 s at 9 fps, 0.25 s at 8 fps); the same beam in facings 0-4/6-7 goes in
   the shot direction, so in context it reads as the shot leaving the rifle, not a part of the head. JSON `upright_fx_fail_entries` FX only.
   Note: it does start at the hood crown in facing 5; if the owner flags it, it is FX-only and changeable without the model. Crop:
   `-rr-rulings-2x_x2.png` bottom row; `-rr-rail_shot-2x_r0-7.png` / `-rr-overwatch_shot-2x_r0-7.png` row 5.
6. **Ruling: blade_strike facing 7 frame 3 swing-trail streaks near the hood top = ACCEPT, not a horn.** Curved lime arc at the right of
   the head from shoulder to about hood-top height (frame 2 the same arc lower), one frame at 10 fps, curved not straight, glowing FX;
   the JSON has no screen-horn hit in blade_strike. Crop: `-rr-rulings-2x_x2.png` row 1, last two tiles.
7. **Note: facing 6 carry rifle (idle, walk, rail 0/5, death 0, blade 5).** The muzzle-up carry puts the rifle up-right beside the head
   at ~45-50 deg, tip at about hood-mid height, clearly a rifle with fittings at @2x: not a horn. It is a departure from the approved
   low ready (front panel), declared by the builder. Crop: `-rr-rulings-2x_x2.png` row 3, tiles 1-3.
8. **Note: death facings 0 and 7 frames 4-5.** Falling back away from the camera, the corpse is foreshortened with the head at the top
   and the feet toward the camera; at 1x x2 frames 4-5 facing 0 it reads more as kneeling/slumped than lying. The rifle lies as a long
   bar to the side (facings 1-3, 5-6) or down-left from the chest (facing 0), on the ground beside the body: not a strut for a corpse
   (sweep strut FAIL 0 in death). Crop: `-rr-death-1x_x2+2x_r0-7.png`, `-rr-rulings-2x_x2.png` row 3.
9. **Note: blade_strike facing 0 frame 1 (@2x).** The rifle held low across the body ends at about knee height down-left; no strut FAIL
   (JSON), reads as a rifle at @2x x2. Crop: `-rr-rulings-2x_x2.png` row 2 tile 1.

## What I looked for / found
- Horn (anything standing upright near or above the blade-hood, all sets, all facings): none in geometry. Near-hood items are the
  slanted facing-4 blade/muzzle stub (item 4), the facing-6 carry rifle (item 7) and FX (items 5-6). Hood top itself: lames flat.
- Strut / extra leg: cloak_crouch facing 0 stock (item 1, REJECT); overwatch facings 0-2 rifle on the block (item 2, accepted);
  rail_shot facings 1-2 frames 3-4 the beam (FX) runs down-left past the feet line, glowing dotted line, transient: not a leg.
- Faithful to the sheet: blade-hood, camo cloak with tatters, cell bandolier, MK2 rifle with bipod and coil glow, stone block,
  mamba palette. Departures: muzzle-up carry (items 4, 7), short beams (doc), reverse grip (item 3).
- Scary not toy at 1x: hooded armoured serpent with long rifle and banded tail, broken silhouette; dark overall at 1x.
- Wind-ups: rail_shot 1-2 motes at the rails; overwatch 2-3 charge; blade_strike 1 cock with hood flared. Present.
- Team colour: verifier PASS (count-based). I did not judge per facing.

## NOT_EXECUTED
- Builder crops `scratch/s11j_m_over_strut_r012.png`, `s11j_m_blade_r0-7.png`, `s11j_m_crouch_r0-7.png`, `s11j_m_over_r0-7.png`,
  `s11e_fx_*` not read (my own crops of the same cells used).
- Builder probes (`s11h_probe.gd`, `s11j_probe.gd`) not re-run; palette guard and preview not re-run; preview GIFs and contact sheet
  not viewed; per-facing team-mask pixel counts not taken; strut WARN count per set (doc: 15) not recomputed from the JSON.
- Spec / BUILDER_BRIEF_M8 / shot list not re-read (budget).
