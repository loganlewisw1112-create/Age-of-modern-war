# Lattice Trooper (Vhessar v2 M8, AI war-android, infantry group)

Vhessar-built AI war-android about 3.3 m tall, fielded in squads (shot list `ai_trooper`, size_m 3.3, group infantry).
Owner-approved concept sheet `/home/claude/vh18/v2/sheets/ai_trooper_m8_concept.png` (M8 sheets approved 2026-12-11,
03:32 direction plus gun bar, 08:37 "approve the rest"). Traces to the M8 interview in `SPEC_v2.md`: AQ1 grounded military
mech style, super-advanced, carved serpent sigils, glowing runes, rivets and panels, glowing sensor array, future assault
rifle; AQ2 dark black-green armour, tarnished bronze trim, venom-green glow (never Machine grey, never orange or red
lights); AQ3 the armoured crystal-lattice core in the chest, glimpsed through vents, flaring on attacks; AQ4 tall
war-android 3-3.5 m, android head with a sensor-array face, chest lattice core, future assault rifle. The model is the
approved one (b6, gun bar by b8); the M8 sprite stage (s10b, s10c) added only the sweep fixes listed below and the
sprite sheets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | stands at low ready, rifle held low, core pulse, head scans left and right, slight bob |
| walk | move | 8 | 10 | yes | digitigrade stride (ph = j/8, stride 0.95 m, lift 0.3), lean 0.28, rifle at low ready, torso twist sway |
| rifle_burst | attack | 6 | 10 | no | wind-up: shoulders the rifle, core flares, sensors lock; three bursts (muzzle flash, 2 / 4 / 3 plasma bolts); recover |
| overdrive_volley | signature | 8 | 9 | no | wind-up: core vents open and flare, the back micro-missile pod swings up beside the right shoulder, hatch opens; volley: rifle bursts plus micro-missiles; recover and stow |
| cover_brace | defense | 4 | 8 | no | drops into a deep crouch, the forearm guard unfolds into a riveted wall plate, rifle braced over it |
| disrupted | disrupted | 6 | 8 | no | arms go slack, crouches, head droops, sensor face and core flicker and dim, sparks from the core, waist and hips |
| death | death | 6 | 8 | no | slumps, tips forward about the feet and lies flat, the rifle drops out to the side, core cracks, glow fades |

Parts: digitigrade armoured legs (ML.leg "digi": actuators, pistons, sigils, three-toed clawed feet); pelvis block with
team enamel skirt plates and an exposed mechanical waist (vertebrae, pistons, cables); V-chest carcass with layered
pectoral plates (runes on the right, serpent sigil on the left), the lattice core housing between them, lit side vents,
collar swept back behind the neck, layered pauldrons (team top tier) over shoulder actuators, back power pack (team,
sigil, heat-sink fins, cables); android head: wedge skull, 7-lens + 2-slit sensor-array face (never one eye), jutting brow,
serpent-jaw cheek guards, flat swept-back crest plate (no horns), cabled piston neck; arms with team forearms and
riveted hands; ML.rifle_v2 future assault rifle (1.55 m, team); back micro-missile pod (ML.missile_rack_v2, 2 x 3 tubes,
team, rune) on a piston arm; forearm guard shield (cover_brace). FX (FX pass only): muzzle flash, plasma bolts, missiles
with trails, sparks.

Cell 100 x 90 at 1x (200 x 180 @2x), pivot (50, 66), unchanged from b6. Out-of-cell check by tag group
(`scratch/s10c_ext.gd`, variants `scratch/s10c_e2.json`): with the s10c bolt spacing no vertex of any frame of
rifle_burst or overdrive_volley leaves the cell (1 px margin) in any facing.

## M8 sprite-stage fixes (s10b, s10c), ORCH decisions (board seq 360) and "ORCH default (builder)"
From the M8 3D frame sweep (`/home/claude/vh18/v2/evidence/m8/ai_trooper-sweep.json`, tool `scratch/s10c_sweep.gd` = a
copy of `scratch/s10b_sweep.gd` with the same checks and thresholds; its explore output also names the tag group of the
worst part). Explore runs: `scratch/s10b_tr1.cand.json`, `scratch/s10c_c1.cand.json` .. `s10c_c4.cand.json` (outputs
`.out`). Every fix moves or angles a part; no feature was added or removed. Constants at the top of
`tools/art/g18_vh2_ai_trooper.gd` (pose keys of the same name override them for the explore runs).
- rifle_burst frames 1-4: aimed 0.3 rad off the body axis (ay 0.3; s10b). The bore faced the camera in facing 1 (dot
  0.84-0.86) and the bolts rose through the head column in facing 5. ORCH default (builder).
- Pauldrons (ORCH seq 360 a): the pauldron plates drop 0.10 m below the shoulder actuator (PD_Z) and the top tier lies
  flatter (PD_T 0.3, inner edge lower). They stood 0.5-1.1 px above the head's screen crown in facings 0-2 in idle, walk,
  rifle_burst and cover_brace (`scratch/s10b_tr_sw2.json`); 0.10 m was the smallest drop that cleared all of them
  (`scratch/s10c_c1.out`). PD_T 0.3 was picked over 0.0 / 0.15 for team-colour readability: with the drop alone the idle
  frame-0 team mask in facing 4 fell to 3 px (verify needs 4); test renders `scratch/s10c_sprite_{A,B,C,D}`, C = final.
- Stowed missile pod (ORCH default (builder), same rule as a): lowered 0.10 m on the back (POD_S). With the pauldrons
  fixed, its top showed 0.5-0.7 px above the crown in walk frames 1-3, facing 0 (`scratch/s10c_tr_sw1.json`).
- Raised missile pod (ORCH seq 360 b): the raised mount moved 0.15 m back, 0.10 m outboard and 0.35 m down and the pod
  pitched 0.43 rad down (level, pointing forward), so it now rises beside and behind the right shoulder, not over it.
  It was a 3D horn (+0.14 m at 0.32 m from the head) and a screen horn up to 2.5 px (`scratch/s10c_c2.out`, grid of 81).
- Missiles (ORCH seq 360 b): launched 2.2 rad outboard-back from the pod axis and 0.1 rad flatter (MSL_Y, MSL_P), the
  second missile staggered outboard (MSL_S -1). Fired along the pod axis they crossed the head column up to 14.1 px
  above the crown (facing 5); every yaw below 2.2 rad still crossed it in facing 5 or 7 (`scratch/s10c_c2.out`, `c4.out`).
- Rifle bore (ORCH seq 360 c): overdrive_volley aims 0.22 rad off the body axis (frames 1-4 and 7; frame 5 0.15, frame 6
  0.30: the traverse is kept but narrowed from -0.15..+0.15); cover_brace aims 0.2 rad off (ramped 0.07 .. 0.2 over the
  4 frames). Bore dot was 0.83-0.87 (overdrive f2-5, facing 1) and 0.81 (cover_brace f3, facing 1); 0.45 failed in
  facing 0 (dot 0.85), so the +0.15 swing could not stay.
- disrupted (ORCH seq 360 a, "reduce the head sag"): chest slump per sag 0.35 -> 0.05 rad (pose key slean) and head droop
  hp 0.45 -> 0.10. The slumped chest carried the head forward and down until the stowed pod and the pauldrons stood
  up to 3.4 px above it (facing 0). Frame 5 spark seed 5 -> 11: seed 5 threw one streak 0.9 px over the crown (facing 0).
- death frames 2-3: the dropping rifle swings down and out to the side (aim -1.2, ay 0.5; DTH_RIFLE). Hanging forward it
  read as a strut under the falling body (9 strut flags, worst 4.9 px into the feet band). ORCH default (builder).
- Plasma bolts (rifle_burst, overdrive_volley): first bolt 0.6 m ahead of the muzzle (was 0.9), spacing 0.55 m (was 1.35)
  (BOLT_0, BOLT_D). The far bolts left the cell by up to 38.8 px in 34 cells (verify: clipped cells in rifle_burst f3-4
  and overdrive_volley f4-5). ORCH default (builder).

## Checks (M8 sweep, every frame of every set x 8 facings)
- Strut / extra leg (rule 1): candidate parts (rifle, arms, pod with its missiles) below the hull line that reach the feet
  band (>= feet line - 6 px at 1x) while off the ground (z > 0.45 m).
- Horn read (rule 2): 3D, any non-head vertex above the head crown within 0.35 m of the head centre (facing 0); screen,
  any non-head vertex (weapons, pod, FX) inside the 0.35 m head column more than 0.5 px above the head's screen crown, all
  8 facings (ORCH board seq 340).
- Single eye (rule 3): rifle muzzle facing the camera (dot >= 0.8) in 3D; dominant round glow blob or any orange/red light
  on the built 1x and @2x sheets (`scratch/s10_eye.py`, `evidence/m8/ai_trooper-eye.log`).
- Legs (rule 4 is for the Ravager and Stalker): leg visibility is reported only (minimum 0.48 in living frames).
- Results: see `evidence/m8/ai_trooper-sweep.log` (per set) and `-verify.log`.

## death: false-positive candidates (ORCH seq 360 d; the reviewer decides)
The only sweep flags left are in death frames 2-5 (screen horn in 24 cells, 3D horn in frames 4-5 facing 0). From frame 2
the body tips forward about the feet (19 deg in frame 2, 37 deg in frame 3, lying flat in frames 4-5), so the head is
no longer the top of the silhouette: the flagged parts are the back pack, pauldrons, stowed pod, arms and a foot of a
body on its way to the ground or lying on it, not a part standing over a standing head. Frames 2-3 are mid-fall, not yet
flat. @2x crops per flagged cell group: `scratch/s10c_death_fp_f2.png`, `_f3.png`, `_f4.png`, `_f5.png`.

## Status at the s10c handoff (build 13:08:24, VERIFY ai_trooper PASS checks=179)
- Final sweep `evidence/m8/ai_trooper-sweep.json`: 336 cells, 34 fail cells: death 24 (false-positive candidates above),
  and 10 cells that PD_T 0.3 (the team-colour fix, chosen after the iteration sweep) brought back: screen horn from the
  flatter pauldron top tier in walk f2/f6, rifle_burst f1-4 and cover_brace f2-3 (facings 0/2). ORCH ruling (board seq 427):
  the pauldron top tier is bulk class (broad plate, not a prong); the review r8d (reviews/m8/ai_trooper.md) judged the
  10 cells from a @2x crop: not a horn, ACCEPT. Cells:
  - walk f2 r2: part 81 0.5 px above at (-0.71, -0.10, 2.84)
  - walk f6 r0: part 89 0.5 px above at (-0.10, -0.71, 2.84)
  - rifle_burst f1 r0: part 95 0.6 px above at (-0.11, -0.71, 2.78)
  - rifle_burst f2 r0: part 95 0.6 px above at (-0.11, -0.71, 2.78)
  - rifle_burst f3 r0: part 95 0.6 px above at (-0.11, -0.71, 2.78)
  - rifle_burst f4 r0: part 95 0.6 px above at (-0.11, -0.71, 2.78)
  - cover_brace f2 r0: part 89 0.5 px above at (-0.03, -0.72, 2.49)
  - cover_brace f2 r2: part 81 0.5 px above at (-0.72, -0.03, 2.49)
  - cover_brace f3 r0: part 89 0.6 px above at (-0.02, -0.72, 2.45)
  - cover_brace f3 r2: part 81 0.6 px above at (-0.72, -0.02, 2.45)
  Iteration sweep with PD_T 0 (`scratch/s10c_tr_sw2.json`) had 0 fail cells outside death but dropped idle f0 facing 4
  below the verifier's team-colour floor, so PD_T 0.3 was kept. Review: ACCEPT with notes (r8d, board seq 446).
- Eye check `evidence/m8/ai_trooper-eye.log`: 0 flag cells of 672. Max bore dot: overdrive 0.79, rifle_burst 0.76,
  cover_brace 0.74.
- Visual read (`scratch/s10c_visual_read.png`): plasma bolts are FX outside the sweep tag groups; in facing 1 the
  rifle_burst / overdrive bolt stream runs from the hip down to about foot level (possible strut read), and in facings
  4-5 it rises steeply beside the head (outside the 0.35 m column). overdrive f4-5 facing 0: a dotted missile trail
  rises steeply just left of the head.

## Known weaknesses
- Raised missile pod: it now sits at shoulder height behind the right pauldron and partly overlaps it, rather than
  popping clearly over the shoulder as on the concept panel (ORCH seq 360 b).
- Missiles leave the forward-facing pod mouth heading outboard and back (2.2 rad off the pod axis), which reads as a
  sideways launch arc rather than a forward volley (ORCH seq 360 b).
- Plasma bolts are 1.0 m long at 0.55 m spacing, so a 4-5 bolt burst reads as one continuous plasma stream, not separate
  bolts.
- disrupted: with the slump almost removed the disruption reads from the slack arms, crouch, flicker and sparks, not
  from a slumped torso.
- Team colour is thin from behind: idle frame 0 facing 4 had 4 team px in the test render (the verify minimum).
- Bronze trim reads orange-ish at 1x (shared M8 note); palette guard log `evidence/m8/ai_trooper-guard.log`.

## Files
- Model: `tools/art/g18_vh2_ai_trooper.gd`; libs `g18_vh2_mech_lib.gd` (ML, not changed), `g18_vh2_ai_lib.gd` (AL),
  `g18_vh2_kit.gd`.
- Sprites: `docs/g19/vhessar_v2/ai_trooper/`. Evidence: `/home/claude/vh18/v2/evidence/m8/ai_trooper-*`.
