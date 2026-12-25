**Verdict: ACCEPT with notes**

Reviewer rev-j (M7 re-review 2, independent: built and fixed none of this). Sheets: `docs/g18/vhessar_v2/strider/` (all PNGs re-exported 00:32-00:33) against `sheets/strider_v3_concept.png` panels 1 (blade cut) and 4 (light guard). Previous reviews: `reviews/m7/strider.md` (rev-g, REJECT) and `reviews/m7/strider_rereview.md` (rev-i, REJECT 1: blade_cut f1 facing 2 blade into the ring; note 2: light_guard f2-f3 vertical pin, facings 4/6).

Verifier re-run: `reviews/m7/strider-rereview2-verify.log` -> `VERIFY strider PASS checks=201` (exit 0; only a Pillow deprecation warning).

Method: I did not use any fixer note. All crops are my own (PIL, NEAREST, terrain-tone background), in `/home/claude/vh18/v2/reviews/m7/rev-j/` with scripts in `rev-j/bin/`. Magenta = pivot/ground line y=74 (edge ticks plus a dotted line); the cyan tick on the right edge = idle hull bottom of the same facing. I viewed every crop listed:
- 1x x4, every frame, all 8 facings: `bc_x4_fc0-3_f0-2.png`, `bc_x4_fc0-3_f3-5.png`, `bc_x4_fc4-7_f0-2.png`, `bc_x4_fc4-7_f3-5.png` (blade_cut), `lg_x4_fc0-3.png`, `lg_x4_fc4-7.png` (light_guard).
- @2x x2, facings 1, 2, 3, 6, 7, every frame: `bc_2x_fc12367_f0-2.png`, `bc_2x_fc12367_f3-5.png`, `lg_2x_fc12367.png`.
- Game size: `gamesize_x1_top_normal_bottom_teamred.png`, at true 1x. It shows idle f0, stride f0, all blade_cut and all light_guard frames, 8 facings; the bottom block has the team-mask pixels painted red.
- Suspect zooms (1x, x2, x4): `zoom_suspects_1x_x2_x4.png`.
- Built, not viewed (superseded by the x4/@2x views): `gamesize_x2_bc.png`, `gamesize_x2_lg_idle_stride.png`.
- Numbers:
  - `rev-j/scan.txt`: per cell, the lowest body pixel, vs the pivot and vs the idle hull bottom of the same facing. Body = alpha>=128, not bright-green FX/lattice/ring, not near-white. It also records the column-wise excess below the idle hull profile, the rise above the idle top, the green (lattice+FX) count and the team pixels.
  - `rev-j/old_vs_new.txt`: the same values for the version rev-i reviewed, rebuilt from rev-i's x4 crops.
  - `rev-j/identity_check.txt`: unchanged-set check, below.

Unchanged sets: I rebuilt rev-i's crops from the CURRENT sheets with rev-i's exact crop code and compared them pixel by pixel with rev-i's saved PNGs.
- Pulse_lance (1x all frames and facings, @2x facings 1/3/5), phase_dash (same coverage), and idle/stride/disrupted/death (frames 0, mid and last, all facings) are all IDENTICAL.
- The blade_cut and light_guard crops differ, as expected.
- So I rely on rev-i's accept for those sets. I spot-checked idle f0 and stride f0 in all 8 facings at game size: hover gap over the ring, green lattice cluster, team bands, dart silhouette. No change.

What I looked for and found:
- **(a) ground contact / legs / struts / stakes:** none in any blade_cut or light_guard cell.
  - The REJECT cell is fixed. blade_cut f1 facing 2: the lowest body pixel went from y=76 (2 px below the pivot) to y=69 (5 px above it). Every other facing-2 frame is at 69-70.
  - No blade_cut cell goes below the idle hull bottom of its facing (dHull >= 0 everywhere).
  - No column projects more than 3 px below the idle hull profile, except blade_cut f1 facing 4. That one is the left blade swung out sideways at 1x height 47 (27 px above the ground). It is not a strut.
  - light_guard held frames f2-f3: no column goes more than 1 px below the idle hull profile in any facing. rev-i note 2's under-hull stub (facings 4/6) is gone.
  - The only below-hull cells left are light_guard f1, facings 3 and 7 (finding 1). They are 1-2 px below the hull, 6 px above the pivot, and on a transitional frame.
- **(b) raised blades as horns / antennae / masts:**
  - The raise is real: blade_cut tops rose by up to 11-13 px versus the previous version (facing 4 f1: top y 28 -> 17; facing 5 f3: 28 -> 17; facing 6 f3: 30 -> 18).
  - The raised blades are broad-based, tapered, faceted and bronze-lipped. At @2x and x4 they read as blades or fins, not horns. There is no head shape; the prow is the front.
  - The closest cases are notes, not defects: findings 2 (light_guard pin, facings 4/6) and 3 (crest of 3-4 blades, blade_cut facing 1 f0/f5; parallel pair, facing 4 f3-f4).
- **(c) attack / guard read:**
  - blade_cut: the wind-up is still visible. f0 raises and locks the blades; f1 swings them out; f2-f4 carry the green scythe arcs around the hull; f5 recovers.
  - One new weak spot: in facings 0-2, f1-f3, the swinging blade is seen edge-on as a thin rod (finding 4).
  - light_guard: the f1 cross, then the held f2-f3 X of edge-blades over the hull. It reads as a guard in all 8 facings.
- **(d) lattice:**
  - blade_cut: the green count is the same or higher than before in every facing. The raised blades frame the cage; they do not hide it. The cage and struts read at @2x in all 5 facings checked.
  - light_guard held, front facings: still mostly covered, slightly better than before (finding 5).
- **(e) team colour:** red-tint view shows team colour in all 8 facings in both sets. blade_cut facing 4 f2-f3 is thinner than before (finding 6).
- **(f) faithful:**
  - Panel 1: a tall raised blade above the lattice and scythe arcs sweeping at hull level, around and under the hull, with the ring clear below. The sprites match, though they show 2-4 raised blades where the panel shows one dominant blade.
  - Panel 4: "edge-blades cross over the lattice". The X cross reads in every facing. In front facings the cross hides more of the cage than the panel does (finding 5).
  - Also seen at @2x: coiled-serpent sigil on the dorsal scales, bronze lips, black-green alloy. No grey, no orange or red light, no single eye.

## Findings

1. (note) **light_guard f1 (transition into the guard), facings 3 and 7:** a crossed edge-blade seen edge-on forms a broad vertical band through the hull.
   - It rises about 5-6 px above the hull top and ends 1-2 px below the hull bottom: lowest body y=68 vs idle hull bottom 66 (facing 3) and 67 (facing 7). That is 6 px above the pivot and about 1-2 px above the back edge of the dashed ring.
   - It is 1 px lower than in the version rev-i passed (67 -> 68).
   - Game-size read: one frame of 4 at 8 fps (125 ms). At 1x it is a dark vertical stripe across the side of the hull. At @2x x2 there is a clear gap to the ring, and it reads as a blade crossing the body, not a leg.
   - Fix idea, optional: start the f1 tilt as in f2 so the edge-on band is not vertical.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-j/zoom_suspects_1x_x2_x4.png` (row 1, panels 1-2), `/home/claude/vh18/v2/reviews/m7/rev-j/lg_x4_fc0-3.png` (row fc3, f1), `/home/claude/vh18/v2/reviews/m7/rev-j/lg_x4_fc4-7.png` (row fc7, f1), `/home/claude/vh18/v2/reviews/m7/rev-j/lg_2x_fc12367.png` (rows fc3 and fc7, f1).
2. (note) **light_guard f1-f3 (f2-f3 held), facings 4 and 6:** the raised crossed blade, seen edge-on, is now a thin vertical pin about 1-2 px wide.
   - It rises 6-7 px above the hull top (top y 30 -> 27 versus before).
   - Nothing remains below the hull (column excess 0 in f2-f3).
   - Game-size read: at 1x a small dark tick on the top of the back. At @2x it is a thin rod with a darker knob at the tip, which is the closest thing to an antenna or mast in the unit.
   - It is single, not a paired horn shape, and it sits where the BACK panel puts the vertical dorsal blade, so I do not reject it.
   - Also in f1: facing 4 has a thin diagonal arm under the left wing, ending about 12 px above the ground. Facing 5 has an arm out to the lower right, about 15 px up. Both are parts of the X, transitional, and do not read as legs at 1x.
   - Fix idea, optional: tilt that blade 15-20 degrees off vertical, or show its flat face, so it reads as a blade and not a pin.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-j/zoom_suspects_1x_x2_x4.png` (row 2, panels 2-3; row 1, panel 3; row 2, panel 1), `/home/claude/vh18/v2/reviews/m7/rev-j/lg_x4_fc4-7.png` (rows fc4 and fc6), `/home/claude/vh18/v2/reviews/m7/rev-j/lg_2x_fc12367.png` (row fc6).
3. (note) **blade_cut raised blades, horn/mast check: pass.** Tops now reach up to 20 px above the idle top.
   - The two closest cases:
     - Facing 1, f0 and f5 (f5 is the last frame, and the manifest sets hold_last): 3-4 near-parallel upward blades form a crest or fan behind the lattice.
     - Facing 4, f3-f4: two near-vertical blades side by side. These are transient swing frames at 83 ms, with the scythe arcs around them.
   - Game-size read: broad, bronze-edged, tapered blades with no head under them (the prow is the front). At 1x they read as a spiky raised crest of blades, and at @2x as blades. Neither reads as horns or antennae.
   - Concept panel 1 shows one dominant raised blade; facing 1 f5 shows 3-4. That is a minor departure, not a defect.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-j/zoom_suspects_1x_x2_x4.png` (row 3: bc f5 fc1, bc f0 fc1, bc f4 fc4), `/home/claude/vh18/v2/reviews/m7/rev-j/bc_2x_fc12367_f0-2.png` (row fc1, f0), `/home/claude/vh18/v2/reviews/m7/rev-j/bc_2x_fc12367_f3-5.png` (row fc1, f5), `/home/claude/vh18/v2/reviews/m7/rev-j/bc_x4_fc4-7_f3-5.png` (row fc4).
4. (note) **blade_cut f1-f3, facings 0, 1 and 2:** the blade swinging out is now seen edge-on as a long thin rod, about 2 px wide and 25-30 px long at 1x, with a dotted bronze edge.
   - It is new in this fix. Dark pixels in the rod region of f1 went 0 -> 39 in facing 0 and 11 -> 52 in facing 1 (old_vs_new rebuild).
   - Game-size read: at @2x it is a straight, pointed, bronze-edged blade. At 1x it reads as a thin stick or spear rather than a broad scythe.
   - It points outward, not up, so it is not a mast. In f2-f3 the green scythe arcs carry the attack read, but in f1 (83 ms) the front-facing swing reads as a rod.
   - Fix idea, optional: roll the blade 20-30 degrees so its flat face shows in the front facings.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-j/zoom_suspects_1x_x2_x4.png` (row 4, panel 2: bc f1 fc0), `/home/claude/vh18/v2/reviews/m7/rev-j/bc_x4_fc0-3_f0-2.png` (columns f1-f2), `/home/claude/vh18/v2/reviews/m7/rev-j/bc_2x_fc12367_f0-2.png` (rows fc1 and fc2).
5. (note) **Lattice:**
   - blade_cut: the green counts are the same or higher than before (for example facing 0 f1: 117 -> 165), and the cage reads at @2x in every frame checked.
   - light_guard held f2-f3, facings 0-2: the crossed blades still cover most of the cage. Green px are 21-27 versus 104-112 in idle. That is slightly better than the version rev-i reviewed (13-23).
   - Game-size read: at 1x, scattered green flecks between the blades, where concept panel 4 keeps the cage visible above the cross. This is the same as rev-i note 5, not a regression.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-j/lg_x4_fc0-3.png` (columns f2-f3), `/home/claude/vh18/v2/reviews/m7/rev-j/lg_2x_fc12367.png` (rows fc1 and fc2), `/home/claude/vh18/v2/reviews/m7/rev-j/gamesize_x1_top_normal_bottom_teamred.png` (columns li f2-f3).
6. (note) **Team colour:** present in all 8 facings in both sets.
   - blade_cut facing 4: f2 has 7 team px and f3 has 5. Before this fix they were 20 and 15: the raised blades turn or cover a band.
   - Game-size read: a small red sliver in the red-tint view, marginal at 1x, on two transient 83 ms swing frames. The unit minimum was already 5 px (disrupted facing 1, rev-i note 7). light_guard is unchanged (facing 4 is 17-22 px).
   - Crop: `/home/claude/vh18/v2/reviews/m7/rev-j/gamesize_x1_top_normal_bottom_teamred.png` (bottom block, row fc4, columns bl f2-f3).
7. (note) **blade_cut facing 1, all frames:** the lowest body pixel is y=74 (gap 0) at x=94-95.
   - This is the tip of the nose-down prow, the same as idle facing 1 (idle hull bottom y=75). It is projection of the forward prow over the front of the ring, not a blade, and it is unchanged from rev-i's version (old_vs_new: 74 -> 74).
   - light_guard facing 1 is 2-3 px clear.
   - Crop: `/home/claude/vh18/v2/reviews/m7/rev-j/bc_x4_fc0-3_f0-2.png` (row fc1).
8. (note, coverage) **Pixel identity of the other sets** was checked only through the crops rev-i saved (`rev-j/identity_check.txt`).
   - Not covered: idle/stride/disrupted/death frames other than 0, mid and last; @2x of those four sets; the masks; and the re-exported `strider_contact.png` and previews.

Summary: 0 REJECT.
- The rev-i REJECT cell (blade_cut f1 facing 2) is fixed, with 5 px of clearance.
- rev-i's borderline under-hull pin in held light_guard is gone.
- No blade in either set touches or points to the ground.
- The raised blades read as blades, not horns. The attack and guard still read.
- The remaining items are notes: a thin pin on the back in held light_guard facings 4/6, the edge-on rod in front-facing swings, the lattice covered in the held front guard, and thin team colour in blade_cut facing 4 f2-f3.
