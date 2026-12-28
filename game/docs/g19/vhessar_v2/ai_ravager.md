# Ravager (Vhessar v2 M8, AI assault brute, vehicle group)

Vhessar-built AI assault brute, about 6 m tall (shot list `ai_ravager`, size_m 6.0). Owner-approved concept sheet
`/home/claude/vh18/v2/sheets/ai_ravager_m8_concept.png` (M8 sheets approved 2026-12-11, 03:32 direction plus gun bar,
08:37 "approve the rest"). Traces to the M8 interview in `SPEC_v2.md`: AQ1 grounded military mech, super-advanced, carved
serpent sigils, glowing runes, rivets and panels, glowing sensor array, missiles and plasma; AQ2 dark black-green armour,
tarnished bronze trim, venom-green glow (never Machine grey, never orange or red lights); AQ3 the armoured crystal-lattice
core under the chest prow, seen through vents, flaring on attacks; AQ5 "assault brute with energised pulsing strong
fists pounding and smashing, shoulder pop out missile racks and back pop out artillery pod(s), leap attacks, super agile
attacks, armoured, less ape like and more MONSTER like in how it moves, one of its attacks its fists slightly transforms
into blades and it swings its fists around itself in 180 degrees". The model is the approved one (b6, guns v2 by b8);
M8 sprite stage (s10) added only the sweep fixes listed below and the sprite sheets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 6 | 6 | yes | knuckle stance (neutral concept pose): body bob, fist energy pulse, head sweeps side to side, slight torso pitch |
| move | move | 8 | 10 | yes | knuckle gallop on the gait phase (ph = j/8, stride 1.6 m): fists reach and plant ahead of the raptor feet, body bob and pitch, yaw sway |
| fist_smash | attack | 6 | 9 | no | wind-up: rears with both charged fists overhead, core flare (concept fist_smash); drives down; impact with a slam ring; ring spreads; recover |
| leap_slam | attack | 8 | 9 | no | coil (crouch, core charging); take-off (air 0.8 m); apex with fists overhead (concept leap_slam, air 2.2 m); peak (2.6 m); dropping fists-first; impact ring; ring spreads; recover |
| missile_artillery | attack | 8 | 9 | no | wind-up: pauldron tiers lift and the shoulder racks rise, the rear shutters crack open over the muzzles; the carapace hatches swing open and the back mortars stand up near vertical (shutters clear); fully deployed (concept); missiles leave the racks; salvo and mortar shells with muzzle flashes; full salvo; last shells; stowing |
| blade_sweep | signature | 8 | 10 | no | fists rise before the face and the serrated blades slide out crossed; wound up to the right, blades held high; the torso turns and the raised blades sweep with it (-1.2 to +1.3 rad, about 145 deg, plus the blade spread) under a sweep-light arc (concept at frame 4, fists carried higher); back to the high guard as the blades retract |
| brace | defense | 4 | 8 | no (holds) | drops into a crouched high guard, fists before the face, elbows tucked; holds the last frame |
| disrupted | disrupted | 6 | 8 | no (holds) | sags, sensor lenses and core flicker and dim, sparks from core, flanks and hips, head droops |
| death | death | 6 | 8 | no | sags, rolls onto its flank and sinks, core cracks, sparks die, glow fades to dark |

Parts: hunched horizontal spine under an armoured carapace of four rows of overlapping riveted plates (sigils, runes, team
plate), low serrated dorsal ridge, chest prow with a big sigil plate over the lattice core, flank vents lit by the core,
hip block with a rear team plate and team tassets; head slung low between the shoulders with an 8-lens sensor cluster
(never one eye), mandible jaw plates and bronze fangs, cabled piston neck; layered three-tier team pauldrons over shoulder
actuators, elbows flared wide with bronze spurs, huge forearms with riveted side armour and rune conduits; energised
fists (four riveted knuckle plates over a glowing energy block, wrist coil rings, capacitor cells, bronze knuckle bar,
sigil plate) that grow serrated blades; short armoured digitigrade raptor legs with actuators, pistons and clawed feet;
shoulder missile racks (ML.missile_rack_v2) that pop up through the pauldrons; back artillery pods (ML.mortar_v2) under
rear sigil/team shutters that swing clear only in missile_artillery. FX (FX pass only): fist charge and field arcs,
missiles and mortar shells, muzzle flashes, slam rings, sweep-light arcs, disrupted sparks.

Cell 220 x 190 at 1x (440 x 380 @2x), pivot (110, 150). Sized from measured 1x vertex extents of every frame of every set
in all 8 facings (scratch/s10_ext.gd): s10 left/right 98 px (blade_sweep blades), up 140 px (missile_artillery shells in
flight), down 30 px, plus margin. Re-measured after the s10b fixes: left/right 85 px (missile_artillery), up 138 px
(missile_artillery frame 6 shells), down 30 px; still inside the cell. The b6 cell (220 x 160, pivot 110,120) clipped the top in missile_artillery frames 5-7
and the leap_slam apex (first verify run, evidence/m8/ai_ravager-verify.log before the rebuild).

## M8 sprite-stage changes (s10), all "ORCH default (builder)"
All come from the M8 3D frame sweep (`/home/claude/vh18/v2/evidence/m8/ai_ravager-sweep.json`, tool
`scratch/s10_sweep.gd`); none adds or removes a feature.
- blade_sweep: the blades now rise 0.6 per 1.0 of level length (M7 strut rule: rise >= 0.51 x level); level blades pointing
  at the camera projected 17-23 px below the feet line and read as struts (first sweep: 256 strut flags, worst 22.8 px).
  The fists and knuckle directions of the key pose now turn with the torso yaw about the yaw pivot, so the blades sweep
  with the body (before, the torso turned while the fists stayed fixed in the ground frame). With the arm check no longer
  skipping arms whose blade is out, the low fists (1.5-1.7 m) reaching toward the camera still projected onto the feet line
  (worst 25.8 px), so the sweep is carried higher and closer: fists 3.0-3.2 m, radius x0.75 (explore run: worst -3.3 px).
  Frames 0 and 7 use the brace high guard with the blades crossed (sliding out / retracting); mixing toward the knuckle
  stance had pointed the half-out blades down into the ground.
- leap_slam: in the air the legs swing forward under the body, reaching down (they were tucked and vanished behind the
  chest in the front facings, 0.00 visible). New optional pose keys `alf` / `arf` (air foot offsets); the concept pose keeps
  the tucked legs.
- fist_smash / leap_slam impact pose: pitch -0.3 -> -0.15 and crouch 0.6 -> 0.5; leap coil: crouch 0.9 -> 0.75, pitch
  -0.2 -> -0.1, feet forward and wider. Both hid the far leg behind the body (0.13 / 0.16 visible).
- brace: high guard (fists 2.2/3.6 and 2.2/3.3 m, before the face). The low guard hung the elbows down to the feet line in
  the front facing (strut read, 4.5 px into the band).
- elbow spurs: their rake is mirrored upward when the forearm is raised (it pointed down under the elbow); unchanged in
  the knuckle stance.
- build() returns inert sweep tags (`r.tags`: part index ranges, mortar muzzles); no geometry change.

## M8 sprite-stage residue fixes (s10b), all "ORCH default (builder)"
From the s10b sweep (`scratch/s10b_sweep.gd`, a copy of s10_sweep.gd with the same thresholds) and explore run
`scratch/s10b_rv1.cand.json` (results `scratch/s10b_rv1.out`); no feature added or removed.
- blade_sweep frames 1-2 (wound up to the right): fists carried at radius x0.85 about the yaw pivot and 0.4 m higher
  (`_swept` gained optional radius scale and lift, defaults unchanged). The right forearm reaching toward the camera
  projected into the feet band in facing 4 (frame 1, 0.6 px) and facing 3 (frame 2, 3.3 px): strut read. Now -6.4 / -3.9 px.
- missile_artillery (ORCH visual note, board seq 331: the raised mortar pods read as a pair of eyes on stalks): the raised
  pod line is near vertical (body frame (0, 0.08, 1), was (0.55, 0.08, 0.85)), so no muzzle face looks at the camera in
  any facing (max muzzle dot 0.61 over all 8 facings and all frames, was 0.92 in facing 1). Shutter timing: frame 0 pods
  0.3 -> 0.1, so the rear shutters are only cracked open and the muzzles stay behind them (at 0.3 the shutter was already
  gone and both muzzles looked straight back at the camera, dot 0.96 in facing 5); frames 1-3 carry no muzzle charge glow
  (new pose key `mchg` 0; the glowing disc and charge ball were the round green "eye" faces), so the muzzles are dark
  bores with lit ports until the mortars fire in frames 4-6 (muzzle flash). New inert pose keys `pdir`, `mchg`, `strav`
  (strav unused, default 1).

## M8 REJECT F1 fix (s10d, s10e, s10f), "ORCH default (builder)" unless marked ORCH ruling
Review r8a F1 (`reviews/m8/ai_ravager.md`): in blade_sweep the two elbow spurs of a raised arm stood straight up on top of
the silhouette as a pair (horn read). Fixed by spur angle only; no feature added or removed.
- s10d: `build()` returns inert sweep tags (head = skull without neck, `head_c`, part groups, spur roots/tips); the spurs
  got their own part (same material and bias). Spur rule (const `SPUR_EL` 0.2): fist above 1.0 m with the forearm level or
  down -> the spurs fold flat along the forearm toward the wrist, never below level; forearm pointing up (fists overhead in
  fist_smash, leap_slam) -> fixed world rake out and back off the elbow at 11.5 deg; lifted spurs clamped to 5.7-55 deg
  world elevation; the knuckle stance (fist on the ground) keeps the approved rake.
- s10e: full pipeline on the s10d model and a report-only "spur in arm" metric (`scratch/s10e_sweep.gd`).
- s10f: the folded spurs lie parallel along the forearm (fold splay 0.4 -> 0). Before, in blade_sweep f1 r1, f4 r7 and
  f6 r6 one splayed spur stood proud of the arm outline inside the head column above the crown (10 / 16 / 7 samples on the
  @2x grid, up to 28.9 px above the crown; `scratch/s10e_rv_proud.json`). After: 0 such cells in all 9 sets. Variants tried
  (`scratch/s10f_exp_m0..m5.json`): splayed fold (m0 = s10d, 3 cells), parallel fold (m1, chosen: 0 cells, no new spur
  flag in any set), along the upper arm (m2 1 cell; m3 parallel 0 cells, but new proud cells in brace), folded into the
  arm underside (m4 / m5, 3 cells each).
- ORCH ruling seq 421: dorsal_ridge = hull crest (bulk class; listed with crops); the blade_sweep fist blades = listed
  (reviewer judges by crop, as r8a F2); the elbow spurs stay prong class.
- ORCH ruling seq 439: elbow-spur screen-horn hits are acceptable only where the spur stays inside its arm silhouette on
  screen (spur_on_top <= 0 px, no spur pixel proud of the arm/bulk outline above the head); leap_slam f0 r3/r7 spur_on_top
  1.1 px (approved stance rake, coil frame) is listed. Seq 477: the 3 cells above had to be fixed by spur angle.

### Sweep (s10f final; `scratch/s10f_sweep.gd`, thresholds unchanged; `evidence/m8/ai_ravager-sweep.json`)
- 480 cells (60 frames x 8 facings), 131 s: strut 0, legvis 0, bore 0, spur_down 0, spur_vertical 0 in every set;
  leg_vis_min 0.21 (blade_sweep; death 0.02, exempt). spur_on_top: leap_slam f0 r3/r7 1.1 px only. blade_sweep: highest
  spur 1.5 px below the bulk top; most upright near-top spur 84.9 deg from vertical (s10e: 70.3).
- Spur in arm (report only): proud inside the head column above the crown: 0 cells in all sets. Proud of the arm outline
  outside the head column, cells (of them above the crown), for the reviewer: idle 48 (42), move 64 (48), fist_smash 40
  (31), leap_slam 45 (35), missile_artillery 64 (56), blade_sweep 21 (16; s10e 30 (22)), brace 0, disrupted 48 (40),
  death 48 (45).
- elbow_spurs screen-horn cells (a spur vertex in the head column above the crown, inside the arm outline there): move 1
  (21.6 px f1 r2), fist_smash 3 (39.8 px f0 r0), leap_slam 2 (41.1 px f1 r2), blade_sweep 10 (28.7 px f4 r7), brace 8
  (4.1 px f0 r3).
- Listed: blade 15 cells (31.7 px, f4 r6); dorsal_ridge screen-horn in every set (max 25.5 px blade_sweep f5 r0), death
  3D horn 2 cells (1.13 m). fx class: fist charge, missile / mortar trails, sweep arcs.
- Eye (`scratch/s10_eye.py`, `evidence/m8/ai_ravager-eye.log`): 960 cells, 0 flag cells.
- Verify (`evidence/m8/ai_ravager-verify.log`): `VERIFY ai_ravager PASS checks=223` after the full build of 15:01:48.

### Crops for the reviewer (@2x)
- s10f build: `scratch/s10f_rv_blade_sweep_2x_r0123.png`, `scratch/s10f_rv_blade_sweep_2x_r4567.png` (8 frames x 8
  facings), `scratch/s10f_rv_incol3_2x.png` (the 3 former fail cells, x2).
- s10e build (splayed fold; only the folded-spur frames differ): `scratch/s10e_rv_{fist_smash,brace}_2x_r0-7.png`,
  `scratch/s10e_rv_leap_slam_2x_r{0123,4567}.png`, `scratch/s10e_rv_listed_2x.png` (leap f0 r3/r7 spur on top, blade
  f4 r6, dorsal_ridge worst cell per set).
- Seen in the s10f blade_sweep crops: no pair of thin upright prongs on top in any facing. Single dark blade tips stand
  above the carapace in r0 f1-f2, r1 f5, r2 f5, r3 f3-f5, r4 f1-f2, r5 f4, r6 f3, r7 f2 (listed blade). In r4 f4-f5 and
  r5 f2-f3 the two blades rake out and up at the two shoulders, far apart, not on the head; in r5 f2, r6 f1-f2 and r7 f1
  long thin rods reach out to the sides (blades edge-on). In the 3 former fail cells the spurs show as short bronze points
  along the top of the raised forearm, not upright. Fists high and legs planted: no strut. Lights are scattered dots and
  sweep arcs; a small lit green diamond shows under the raised arm in the 3 former fail cells (not round; eye check 0).

## Checks (M8 sweep, every frame of every set x 8 facings)
- Strut / extra leg: candidate parts (weapons, raised arms and blades) below the hull line that reach the feet band (>= feet
  line - 6 px at 1x) while off the ground. Planted knuckle fists (fist within 0.9 m of the ground) are supports by design.
- Single eye: unshuttered muzzle facing the camera (3D), dominant round glow blob or any orange/red light on the built 1x
  and @2x sheets (`scratch/s10_eye.py`). The mortar muzzles open only in missile_artillery (allowed by the brief).
- Mech legs: share of each leg not hidden behind a nearer hull face, >= 0.20 in every non-death cell.

## Known weaknesses
- Bronze trim reads orange-ish at 1x (b6/b8 note); the palette guard log is `evidence/m8/ai_ravager-guard.log`.
- The legs are short for the body: the smallest visible leg share in a living frame is 0.21 (blade_sweep) and 0.22
  (leap_slam); death frames go down to 0.02 (the hull lies on the legs; death is exempt).
- missile_artillery: the mortar wind-up charge glow is gone from frames 1-3 (dark muzzles until the flash) and the pods fire
  almost straight up, steeper than on the approved concept panel (57 deg there); both are ORCH-directed fixes (seq 331).
- blade_sweep turns the arms rigidly with the torso (no lag or follow-through in the arms), and its fists ride higher than
  on the concept panel (3.0-3.2 m vs 1.5-1.7 m).
- The 1x cell is tall (190 px) because of the mortar shells in flight in missile_artillery.

## Files
- Model: `tools/art/g18_vh2_ai_ravager.gd` (NAME, SIZE_M, CELL, PIV, poses(), kit(), sets(), build()); libs
  `g18_vh2_mech_lib.gd` (ML), `g18_vh2_ai_lib.gd` (AL), `g18_vh2_kit.gd`, `g18_vh2_hard.gd`.
- Sprites: `docs/g19/vhessar_v2/ai_ravager/` (sheets 1x/@2x, masks, icon, manifest, preview GIFs, contact sheet).
- Evidence: `/home/claude/vh18/v2/evidence/m8/ai_ravager-{build,guard,preview,verify,sweep,eye}.log`, `ai_ravager-sweep.json`.
