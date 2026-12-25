# ai_ravager: M8 RE-REVIEW after REJECT F1 (r8e, two-key; I built none of it) - 2026-12-11

**Verdict: ACCEPT with notes** (r8a F1 closed; 0 REJECT findings; 6 notes.)

Inputs: first verdict `reviews/m8/ai_ravager.md` (r8a, REJECT F1), doc `$G/docs/g18/vhessar_v2/ai_ravager.md` section
"M8 REJECT F1 fix (s10d, s10e, s10f)", sprites from the s10f build 15:01:48 (sheet mtimes 15:01), `scratch/s10f_chain.sh` / `.status`,
board seq 417/421 (prong_class), 427 (pauldron_ruling, bulk-class example), 439 (spur_in_arm), 365 (ledger.screen_horn_triage), 477.

## Re-run numbers (mine vs builder s10f)
| Check | r8e (this re-review) | Builder s10f (evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY ai_ravager PASS checks=223` (reviews/m8/ai_ravager-verify-rr.log) | PASS checks=223 (ai_ravager-verify.log) | yes |
| sweep `scratch/s10f_sweep.gd`, run from $G via `scratch/s10f_run.sh` as in s10f_chain.sh | 480 cells, 459 fail cells, 141 s (reviews/m8/ai_ravager-sweep-rr.log, -sweep-rr.json) | 480 / 459, 131 s | yes: JSON identical after dropping secs/eye |
| eye `scratch/s10_eye.py` | 960 cells, 0 flag cells (reviews/m8/ai_ravager-eye-rr.log) | 960, 0 | yes |

From my JSON (per_set and rows):
- strut 0, legvis 0, bore 0, spur_down 0, spur_vertical 0 in all 9 sets; leg_vis_min 0.21 (blade_sweep), death 0.02 (exempt).
- spur_on_top: leap_slam f0 r3 and f0 r7 only (1.1 px). blade_sweep spur_above_max -1.5 px, most upright near-top spur 84.9 deg from vertical.
- Spur in arm: `spur_proud_in_column_px2 > 0` in 0 cells of all 9 sets. Spurs proud of the arm outline outside the head column (cells, of them above the crown):
  idle 48 (42), move 64 (48), fist_smash 40 (31), leap_slam 45 (35), missile_artillery 64 (56), blade_sweep 21 (16), brace 0, disrupted 48 (40), death 48 (45). Same as the doc.
- hard_fail_cells 26 (blade_sweep 10, brace 8, fist_smash 3, leap_slam 4, move 1). All are elbow_spurs scrhorn cells (spur vertex in the head column above the crown) or the two leap_slam spur_on_top cells; none has a spur pixel proud of the arm outline in the head column. Under ORCH seq 439 these are acceptable once a crop confirms; confirmed below (finding 3).
- Listed / bulk: blade 15 cells (31.7 px, f4 r6); dorsal_ridge scrhorn in every set (max 25.5 px blade_sweep f5 r0), dorsal_ridge 3D horn death 2 cells (1.13 m, f5 r0); fx (fist charge, missile 61.4 px, mortar 93.9 px, sweep arcs 27.0 px).
- All of these equal the doc's numbers.

## Crops read (all in /home/claude/vh18/v2/reviews/m8/, tool r8e_tools.py)
- `ai_ravager-blade_sweep-1x_x2-rr.png`: 1x, 8 facings x 8 frames, NEAREST x2.
- `ai_ravager-blade_sweep-2x_r0123-rr.png` and `ai_ravager-blade_sweep-2x_r4567-rr.png`: @2x, every frame. In the r4567 image the row labels r0-r3 stand for facings 4-7 (label bug in my tool).
- `ai_ravager-fist_smash+brace-1x_x2-rr.png`: fist_smash 6 frames and brace 4 frames, 8 facings each.
- `ai_ravager-leap_slam-1x_x2-rr.png`: 8 frames x 8 facings.
- `ai_ravager-listed-cells-2x-rr.png`: @2x single cells, labelled. It holds the worst proud-spur cell for idle, move, missile_artillery, disrupted, death, fist_smash and leap_slam; the elbow_spurs scrhorn worst cells (fist_smash r0 f0, leap_slam r2 f1, move r2 f1, brace r3 f0, blade_sweep r7 f4); leap_slam r3/r7 f0 spur_on_top; blade r6 f4; dorsal ridge r0 f5; and the death ridge 3D-horn cell r0 f5.

## Ruling on r8a F1 (upright paired prongs): CLOSED
- Former cells r0 f1-f3 and r1 f1, plus r0 f4, r2 f1, r5 f6, r6 f5, r7 f5-6. In the @2x and 1x crops above, no pair of thin upright prongs stands on top of the silhouette.
- Where the raised forearm used to carry the vertical pair (r0 f1-f3, r1 f1), the top now shows one broad dark blade raised up-right with the green sweep light. The spurs lie flat along the forearm and do not show as separate points at 1x.
- Numbers agree: 0 cells proud in the head column, spur_vertical 0, the most upright near-top spur is 84.9 deg from vertical, and the highest spur is 1.5 px below the bulk top.
- I checked every set and facing at 1x (blade_sweep, fist_smash, leap_slam, brace) and the listed @2x cells for the others. No upright prong pair is left in any set or facing.

## Rulings on the listed items
1. **Single blade tips above the carapace in blade_sweep: ACCEPT as not a defect.**
   - Cells: r0 f1-f2, r1 f5, r2 f4-f5, r3 f2-f5, r4 f1-f2, r5 f1/f4, r6 f3, r7 f1-f2.
   - Each is one broad, dark, wedge-shaped blade standing above the carapace, alone. It moves to a new place every 1-2 frames and is followed by the sweep arc.
   - It is a weapon swing, not a paired head spike. It reads as a dorsal fin for one frame, the same as r8a F2. Note 1 keeps the faithfulness point.
   - Crops: `-2x_r0123-rr.png` (r1 f5, r2 f5, r3 f3-f4), `-2x_r4567-rr.png` (facing 4 f2, facing 5 f4, facing 6 f3, facing 7 f2), `-listed-cells-2x-rr.png` (blade_sweep r6 f4, 31.7 px).
2. **Two blades raking at the shoulders (r4 f4-f5, r5 f2-f3): ACCEPT as not a horn read. This is the closest call in the set (note 2).**
   - In facing 4 f4-f5 and facing 5 f2 the two fist blades rise out and up from the two arm ends at about 25-60 deg above horizontal. Together they make a wide "V" whose arms are a full shoulder width apart (about 60+ px at @2x).
   - Not a horn read, for four reasons:
     - They come from the fists at the outer ends of the arms, not from the head. The head is not on the top line in these rear facings.
     - They are not parallel and not near-vertical.
     - They are broad blades, not thin prongs.
     - They last 2 frames of a swing.
   - Facing 5 f3 has one short near-upright rod at the left shoulder and a horizontal rod at the right, so it is not a pair.
   - Crop: `-2x_r4567-rr.png`, rows labelled r0 and r1 (= facings 4 and 5), f2-f5.
3. **Thin side rods (r5 f2, r6 f1-f2, r7 f1): ACCEPT as not a defect.**
   - They are the fist blades seen edge-on. They point sideways at 20-45 deg, one on each side, and their tips are far apart.
   - They are not on the head and not upright. They land nowhere near the feet line (strut 0, worst reach -1.9 px).
   - Crop: `-2x_r4567-rr.png` (facing 5 f2, facing 6 f1-f2, facing 7 f1).
4. **leap_slam f0 r3 and r7, spur_on_top 1.1 px: ACCEPT as not a defect.**
   - Knuckle-stance coil frame. The spurs are short bronze points at mid-body height on the lowered forearm, pointing out. The 1.1 px "on top" is local to the arm, not above the head.
   - No upright pair is visible at 1x (`-leap_slam-1x_x2-rr.png` r3 f0, r7 f0) or at @2x (`-listed-cells-2x-rr.png`).
   - It holds for 1 frame before the leap.
5. **Spurs proud of the arm outline outside the head column (idle, move, missile_artillery, disrupted, death; also fist_smash, leap_slam, blade_sweep): ACCEPT as not a horn read.**
   - Sampled worst cells at @2x:
     - idle r3 f4
     - move r0 f2, r0 f7
     - missile_artillery r0 f2
     - disrupted r0 f3
     - death r0 f5
     - fist_smash r1 f1 (126 px2), r0 f0
     - leap_slam r0 f1, r2 f1
   - In the lowered sets the spurs are short bronze thorns at the elbows, at the sides of the body. They rake out and down-out (lowered elevation 37-58 deg). They are below the top line and beside the head, not over it.
   - In fist_smash and leap_slam (fists overhead), the spurs stick out roughly horizontally from the raised elbows. That is the seq 439 overhead clause: elbows far above the hull line.
   - The 1x sheets show them as 1-3 px bronze points along the arm. In no cell do they form a paired upright shape.
   - This matches the approved FRONT panel's elbow spurs, which rake outward.
   - Crop: `-listed-cells-2x-rr.png` (top row).
6. **Elbow-spur screen-horn hard-fail cells (26 cells, worst leap_slam r2 f1 41.1 px, fist_smash r0 f0 39.8 px, blade_sweep r7 f4 28.7 px, move r2 f1 21.6 px, brace r3 f0 4.1 px): ACCEPT under ORCH seq 439.**
   - The JSON shows 0 proud pixels in the head column for every one of them.
   - At @2x the spur sits inside the arm or fist outline (blade_sweep r7 f4, brace r3 f0, move r2 f1), or sticks out horizontally from an overhead elbow (fist_smash, leap_slam).
   - Crop: `-listed-cells-2x-rr.png`.
7. **Dorsal ridge (bulk class per seq 421; scrhorn max 25.5 px blade_sweep f5 r0; death 3D horn 1.13 m f5 r0): ACCEPT as not a horn read.**
   - At @2x it is a low serrated crest running along the carapace centreline: a row of short, broad bumps, not two thin points.
   - It is above the head on screen only because the head is slung low and forward (seq 421).
   - In death r0 f5 the 1.13 m "horn" is the crest of the rolled carapace.
   - Crops: `-listed-cells-2x-rr.png` (blade_sweep r0 f5, death r0 f5).
8. **FX (fist charge, missile and mortar trails, sweep arcs; ledger seq 365): ACCEPT.**
   - The fist charge is a pair of glowing balls on the fists, which sit on thick arms. It is the approved wind-up, not a thin prong.
   - The sweep arcs are crescents. The trails were judged in r8a; their numbers are unchanged.
   - Crops: `-fist_smash+brace-1x_x2-rr.png` (f0-f1), `-leap_slam-1x_x2-rr.png` (f1-f3).

## Findings (all notes)
1. **Note (faithful, carried from r8a F2).**
   - The blade_sweep fists still ride high (3.0-3.2 m, concept 1.5-1.7 m), so single blade tips stand above the carapace in about 18 cells.
   - The doc lists this as a known weakness, and ORCH seq 421 lists the blade class for reviewer judgement. See ruling 1.
2. **Note (closest horn-like read): the wide blade "V" at facing 4 f4-f5 and facing 5 f2.**
   - Ruled not a horn (ruling 2). If the owner is strict about any upward pair, this is the cell to show him.
   - Crop: `-2x_r4567-rr.png`.
3. **Note (tool): hard_fail_cells stays 26 in the JSON even though ORCH seq 439 accepts these cells.**
   - The tool does not apply the seq 439 inside-the-arm test to its hard_fail count. Anyone reading `hard_fail_cells` alone would see a fail.
   - Source: per_set in `ai_ravager-sweep-rr.json`.
4. **Note (carried from r8a): team colour in missile_artillery facing 1 drops to 2-3 px per frame in frames 1-7.** I did not re-measure it (NOT_EXECUTED); it is not part of this fix.
5. **Note (carried from r8a): brace frame 0 is already the guard (a cut, then a small settle), and it holds.**
   - Seen again in `-fist_smash+brace-1x_x2-rr.png`, where brace f0-f3 differ only slightly.
6. **Note (carried): the bronze reads orange-brown at 1x, and the 1x read is dark and muddy on mid-grey.**

## What I looked for, and what I found (sets seen this time: blade_sweep, fist_smash, leap_slam, brace every frame at 1x; blade_sweep every frame at @2x; other sets by listed @2x cells)
- **Horn:** F1 is closed. Rulings 1-7 cover everything left that stands up. No paired upright prongs on the head or top line in any cell I saw.
- **Strut:** strut 0 in all sets. The low blades and edge-on rods in blade_sweep sit at knee height or higher, and the fists in fist_smash f3-f5 are planted (impact).
- **Single eye:** eye 0/960. The former r0 f2 flag is gone. Fist charges come as pairs.
- **Mech legs:** the digitigrade armoured legs are visible in every living frame of the four sets I viewed; leg_vis_min 0.21.
- **Wind-ups:**
  - fist_smash f0-f1: rears up with the fists overhead.
  - leap_slam f0 coil, then f1-f3 airborne with the fists up.
  - blade_sweep f1-f3: wind-up, then the sweep in f4-f6.
  - All unchanged from r8a.

## NOT_EXECUTED
- 1x sheets enlarged 2x for idle, move, missile_artillery, disrupted and death: this re-review sampled those sets only through @2x listed cells. Their geometry changed only in the folded-spur frames, per the doc.
- @2x full rows for fist_smash, leap_slam and brace (only the listed cells at @2x).
- Team-mask count re-measure, palette guard re-run, contact sheet and preview GIFs.
- SUMMARY file: not asked for in this re-review.
