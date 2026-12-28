# Viper Marksman (Vhessar v2, infantry, M8 Viper caste)

The long-range warrior of the Viper special-forces caste, 2.95 m (shot list size_m). Owner-approved concept sheet
`/home/claude/vh18/v2/sheets/viper_marksman_m8_concept.png` (approved 2026-12-11, 03:32 gun direction + 08:37 "approve
the rest"). Traces to: WQ0 ("one long range"), WQ1 a + b + c (special-forces power armour, hunter camo cloak and bone
blades, ornate bronze-black war-guard finish), WQ2 (the armoured blade-hood as caste mark, NO horns; advanced guns: the
MK2 rail-plasma sniper rifle), WQ3 (every warrior carries a bone blade: the hip bone blade). Body: the shared predator
kit (Q1 Q2 Q9: green scaled digitigrade serpent-predator, tail, forked tongue, fangs). Model by b7 (M8 concept stage);
M8 sprite stage by s11 (recover-frame arc/hit fix), s11b (pose keys in `sets()`, three optional pose keys in `build()`,
the cell), s11e (the one-handed rifle angle, blade / tail / neck pose keys; pose keys in `sets()` only), s11h (upright
check fixes: tail carry, carry tilt, stone block cap) and s11j (blade_strike 2-3 reverse grip).

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing bob, the blade-hood breathes (flare 0.32..0.44), tongue flicks, head turns, tail sways; rifle carried two-handed, muzzle raised |
| walk | move | 8 | 10 | yes | stalking walk on the gait phase (ph = j/8, stride 0.95 m), bob, tail sway, tongue tasting, rifle carried two-handed |
| rail_shot | attack | 6 | 9 | no | raises and shoulders the rifle; wind-up: venom motes and arcs gather at the rails (charge 0.5, 1.0, hood flares); fires: muzzle flash + rail beam 2.4 m; recoil, the beam fades (1.6 m); recover |
| blade_strike | attack | 6 | 10 | no | the rifle goes to the right hand, held low across the body (muzzle to the left and back); draws the bone blade, cocks it across the chest (wind-up, hood fully flared, jaws wide); flat slash with a venom trail, the blade turned into reverse grip along the forearm (s11j); impact burst at the blade tip; follow-through; recover to the two-hand carry |
| overwatch_shot | signature | 8 | 8 | no | kneels behind a broken stone block, sets the bipod on it, sights (charge 0.4, 1.0, hood flares); long charged rail shot (beam 2.4 m), the beam fades (1.6 m), the coils cool, rises |
| cloak_crouch | defense | 4 | 8 | no (holds) | drops low, the hood folds, the cloak closes and the scales dim to the camo (dim 0.65); the rifle is held low across the body; holds the last frame |
| death | death | 6 | 8 | no | hit recoil (hood snaps wide), stagger (the rifle is flung up and out), knees buckle, falls back; the arms flop out to the ground, the rifle lies to the side; runes and eyes fade |

Parts: predator body (digitigrade legs, banded tail, keel chest), viper head with fangs and forked tongue, the ARMOURED
BLADE-HOOD (shingled bronze-edged black lames, bronze blade edge on the rims, crown band, one rune band; widened
1.12 x 1.06 at 1x by the shared viper lib), skull lames lying flat (no horns), serpent-forged power armour in the
war-guard finish, long hunter camo cloak with ghillie tatters and the team band, rail-cell bandolier (5 glass cells in
bronze clips), MK2 rail-plasma sniper rifle (bipod, optic, coil rails), bone blade (sheathed at the left hip, or drawn in
the left claw), the stone block under the bipod (overwatch only). Team colour: pauldron caps, tassets, cloak band. FX (FX
pass only): charge motes and arcs, muzzle flash, rail beam, venom swing trail, impact burst, grit.

Cell 140 x 100 at 1x (280 x 200 @2x), pivot (70, 66). b7's 100 x 86 / (44, 60) had no room for the rail beam (7 m in
rail_shot, 11 m in overwatch_shot: measured 116 px and 164 px from the pivot, `scratch/s11b_probe.gd` extents, matched
against a temp 300 x 200 render `scratch/s11b_sprite/`). s11b shortened the beams to 2.4 / 1.6 m and widened the cell;
the widest frame now reaches 66 px left/right, 51 px up and 22 px down from the pivot (probe extents, all 8 facings).

## Sprite-stage changes (s11b, M8) and why
Evidence: `/home/claude/vh18/v2/evidence/m8/viper_marksman-sweep.json` (+ `-sweep.log`; every frame of every set and the
5 concept poses, 8 facings, FX on, HD off, DENS 1; tool `/home/claude/vh18/v2/scratch/s11b_sweep.gd` = s11_sweep.gd with
the same thresholds plus set-only counters), `-build.log`, `-guard.log`, `-verify.log`. Pre-fix data:
`/home/claude/vh18/v2/scratch/s11_pre/viper_marksman-sweep.json` (43 strut-FAIL frames, 17 screen-horn frames).
New pose keys in `build()`, used by the sprite sets only (the concept poses in `poses()` are unchanged):
`tilt` (lift the rifle line after the two-hand solve), `sheath` (angle of the sheathed hip blade, radians above level
behind), `blift` (raise the drawn blade).
- Strut read, sheathed bone blade (every set): it hung almost straight down the left leg (rise/level -3.92) and its tip
  reached the shins in facings 1-4. It is now angled back and up behind the hip (`sheath` 0.55 rad, rise/level 0.61),
  same anchor, same blade. ORCH default (builder).
- Strut read, two-hand carry (idle, walk, cloak_crouch 0, death 0, rail/overwatch transitions): at low ready the 2 m
  rifle projected down past the feet in facing 1 (to 0.28 m below the ground line). The support arm is raised
  (`la` [0.79, -0.39, 0.05] -> [1.08, -0.6, 0.05]); the rifle follows the two-hand solve, so the left claw stays on it
  (0.01 m from the fore-grip, probe). The muzzle is now raised instead of lowered. ORCH default (builder).
- rail_shot: upright stance (lean 0.15 -> -0.05) and the aim lowered 0.1 (`tilt` -0.1): leaning, the aimed barrel
  reached the shins in facing 1, and seen from behind (facing 5) the barrel and the charge motes rose 0.09-0.12 m over
  the hood on screen. Beam 7 / 3 m -> 2.4 / 1.6 m (cell).
- overwatch_shot: aim lowered 0.12 (`tilt` -0.12): the far barrel and the charge motes rose over the hood on screen in
  facing 5 (0.06-0.13 m). Beam 11 / 5 m -> 2.4 / 1.6 m (cell).
- blade_strike: one-handed, the rifle hung muzzle-down (a strut down to 1.24 m below the ground line); it is now held up
  and out to the right (`cd` (0.6, 0.8, 0.8) in frame 0, (0.3, 1.0, 0.75) after, `cdw` 3-4). The drawn blade is lifted
  (`blift` 0.5, 0.8 in frames 0 and 4; it pointed at the shins). The slash starts lower (`la` [1.2, 0.75, 0.6] ->
  [1.05, 0.75, 0.6] in frame 2) and the swing trail is lowered 1.25 -> 1.05 (frame 2's blade rose over the hood in
  facing 7). Frame 5 returns the arms to the two-hand carry and drops the strike neck (the extended neck put the head
  under the right pauldron on screen in facing 1). Frame 4 now nulls arc/hit explicitly (a nested `AL.with` dropped the
  null and the mixed arc raised the `String` error again during iteration).
- cloak_crouch frames 1-3: crouched this low the level rifle ran 1.5 m past the feet on screen; it is now held up at the
  right side (`cd` (-0.3, 1.0, 0.7), `cdw` 4.0).
- death: the arms flop out to the ground (end angles ra [-0.25, 0.9, 0.3], la [-0.25, 0.9, 0.3], as the Tactician) instead
  of pointing at the sky after the back-fall (screen horn 0.69 m in facing 4 before); frame 1 flings the rifle up and
  out to the right (hanging forward it reached 0.40 m below the ground line).

Result (sweep JSON, set frames only, 42 frames x 8 facings): 3D horn 0, screen horn 0, strut FAIL 8 frames
(overwatch_shot 0-7, see below), strut WARN 21 entries. Yaw equivariance 0.0000 m. Verify: see `-verify.log`.

ORCH defaults (builder): all the s11b changes above; fps values and set timing from b7; the hood flare is 1.0 in the
wind-up frames (blade_strike 1-3, overwatch 3) and 0.75-0.9 while aiming.

## Sprite-stage changes (s11e, M8; ORCH board seq 338 upright rifle and seq 340 screen-horn rule) and why
Evidence: `/home/claude/vh18/v2/evidence/m8/viper_marksman-sweep.json` (+ `-sweep.log`; tool `scratch/s11c_sweep.gd` = the
s11b sweep with the seq 340 rule: every vertex whose screen projection lands in the head column above the body-only
hood-top line is a hit, no 3D distance limit; thresholds unchanged), `-build.log`, `-guard.log`, `-verify.log`. Pre-fix
data under the same rule: `/home/claude/vh18/v2/scratch/s11c_pre/viper_marksman-sweep.json`. Probes:
`/home/claude/vh18/v2/scratch/s11e_m1.log` .. `s11e_m4.log` (tool `scratch/s11e_probe.gd` = s11f_probe.gd + per facing:
the rifle's screen angle, its highest point against the body-only hood-top line, its lowest point against the knee
line; summary `scratch/s11e_msum.py`). Pre-edit unit file: `scratch/s11e_marksman_pre.gd`.
- Upright rifle, blade_strike frames 0-4 and cloak_crouch frames 1-3 (seq 338): held up and out to the right
  (`cd` (0.6, 0.8, 0.8) / (0.3, 1.0, 0.75) / (-0.3, 1.0, 0.7)), the one-handed rifle stood as a stick behind or through
  the head seen from the right-rear (facing 3: 0.42-0.58 m over the hood-top line; s11c sweep part 16 +0.20..+0.51 m).
  22 directions were probed (`s11e_m1`..`m3`): every raised or out-to-the-side direction left the rifle over the
  hood-top line in some facing, every downward one failed the strut check (rifle tip in the shin zone). It is now
  held LOW ACROSS THE BODY, muzzle to the left and back, rising (`cd` (-0.6, -1, 0.35), `cdw` 4; frame 0 rise 0.3), as
  the Heavy's s11f cannon. `s11e_m4.log`: in every facing its highest point is 0.25 m or more below the hood-top line
  (blade_strike 0) and 0.39 m or more in the other frames; no rifle strut FAIL. Same rifle, same hand. ORCH default
  (builder).
- blade_strike frame 3, tail (part 2) over the hood on screen in facing 1 (+0.78 m): the tail sways out (`tail` -2.5,
  as the Tactician's s11f fix; -2.0 still left +0.06 m, `s11e_m3.log`). Pose key only.
- blade_strike frames 0, 1 and 4, the drawn bone blade (part 17) over the hood seen from behind (facings 5-6,
  +0.08..+0.26 m): frame 0 `blift` 0.8 -> 0.6, frame 1 `blift` 0.5 -> 0.0, frame 4 the slash arm `la` -> [0.8, 0.75, 0.6]
  with `neck` 0.1 (the neck change also removes the body part 7 hit in facing 1, +0.10 m). No bone-blade strut FAIL
  (`s11e_m3.log`, `s11e_m4.log`).
- blade_strike frame 5 (recover, two-hand carry): the muzzle rose over the hood in facing 5 (+0.16 m); the carry is
  tilted down 0.2 (`tilt` -0.2) in that frame; highest rifle point now 0.05 m under the hood-top line, no strut FAIL.

Result (sweep JSON, 42 set frames x 8 facings): 3D horn 0, screen horn 6 frames (5 FX-only, 1 stone block; listed below;
was 11), strut FAIL 8 frames (overwatch_shot 0-7, unchanged), strut WARN 24 entries (was 21). Yaw equivariance 0.0 m.
blade_strike and cloak_crouch: no screen-horn hit except the blade_strike frame 3 FX trail. Verify: `-verify.log`.

### FX ledger and screen-horn residue (ORCH ledger rule: the reviewer decides by crop)
- rail_shot frames 3-4, facing 5: rail beam (part 19) +0.45 / +0.38 m over the hood-top line, about 2 m from the head.
  Crop `/home/claude/vh18/v2/scratch/s11e_fx_rail_r5_f34.png` (@2x).
- overwatch_shot frames 4-5, facing 5: rail beam (part 20) +0.61 m and beam end / motes (part 21) +1.14 m, 2.6-3.4 m from
  the head. Crop `/home/claude/vh18/v2/scratch/s11e_fx_over_r5_f457.png` (@2x, frames 4, 5, 7).
- blade_strike frame 3, facings 6-7: venom swing trail / impact FX (part 20) +0.56 / +0.43 m, about 1 m from the head.
  Crop `/home/claude/vh18/v2/scratch/s11e_fx_blade_r67_f3.png` (@2x).
  s11j final sweep: no screen-horn hit in blade_strike (the FX still shows on the composite, facing 7 frame 3).
- NOT FX: overwatch_shot frame 7, facing 5: part 17 is the STONE BLOCK under the bipod (part map
  `scratch/s11e_parts.log`: overwatch_shot:7 has 19 parts, no FX part), 4 vertices +0.14 m over the hood-top line, 1.8 m
  from the head (the block is sized from the bipod feet height, so it is taller while the sniper rises). Not changed by
  s11e; same crop as above (frame 7). The FX crops were saved, not viewed by s11e.
  FIXED by s11h (`rock_hz` 0.285 m): s11j final sweep has no screen-horn hit in overwatch_shot 7.

## Sprite-stage changes (s11h + s11j, M8; ORCH sweep.gap2 upright-near-head check, board seq 518) and why
Evidence: `/home/claude/vh18/v2/evidence/m8/viper_marksman-sweep.json` (+ `-sweep.log`; tool `scratch/s11g_sweep.gd` = the
s11c sweep plus the seq 518 upright check: a non-FX connected piece above the hood top within 1.35 screen-horizontal m of
the head point, axis <= 30 deg from vertical, elongation >= 1.5 = FAIL; s11c thresholds unchanged), `-build.log`,
`-guard.log`, `-verify.log`. Baseline under the same tool: `/home/claude/vh18/v2/scratch/s11h_g0.log` (26 set frames with
an upright geometry FAIL). Pre-edit unit files: `scratch/s11h_mark_pre.gd` (s11h), `scratch/s11j_mark_pre.gd` (s11j).
s11h (probes `scratch/s11h_p1.log`, `s11h_p1g.log`, `s11h_p1e.log`; tool `scratch/s11h_probe.gd`):
- Two-hand carry muzzle (part 16) over the hood seen from behind (facings 4-5, +0.07..+0.28 m) in idle, walk,
  cloak_crouch 0, rail_shot 0 / 5, overwatch_shot 0 / 7: carry tilt `tilt` -0.25 (idle), -0.2 (walk, rail 0 / 5), -0.25
  (overwatch 0 / 7). cloak_crouch 0 is now a copy of idle 0.
- Tail (part 2) standing up beside the hood (cloak_crouch 1-3 facing 1, +0.64..+1.12 m; blade_strike 3 sway curl, +2.01 m):
  the blade_strike frame-3 sway (`tail` -2.5) is removed and the tail is carried low by pitch about its root
  (`VL.tail_carry`, existing lib function, new `tail_el` key in `build()`): blade_strike 0-5 `tail_el` -0.3,
  cloak_crouch 1-3 -0.3 (-0.2 left the tail top +0.08 m over the blade-hood-alone line, `s11h_p1g.log`).
- blade_strike 1-3, strike neck lifting body armour (part 7) over the hood in facings 0-2 (+0.07..+0.08 m): `neck` 0.5 -> 0.3;
  frames 2-3 the right claw on the low rifle over the hood in facings 6-7: `ra` [0.05, 0.3, 0.7].
- death 1: rifle flung up stood over the hood (facing 3, +0.38 m): `cd` (-0.6, -1, 0.35), low across the body; death 4-5
  `tilt` -0.3.
- overwatch_shot 7: the stone block grew with the rising bipod feet (hz 0.285 -> 0.616 m, `s11h_p1.log`) and stood
  +0.14 m over the hood seen from behind (facing 5): new `rock_hz` key caps it at frame 6's height (0.285 m).
- Facing-4 stick (s11e residue 3) identified (`s11h_p1.log`): blade_strike 0-1 = the drawn bone blade (part 17), 42-49 deg
  from vertical (slant, no upright FAIL); blade_strike 5 = the carry muzzle (part 16), lowered by the carry tilt.
s11j (probe `/home/claude/vh18/v2/scratch/s11j_p1.log`, tool `scratch/s11j_probe.gd` = s11g_sweep.gd strut + upright
checks on single-frame variants; gate sweep `scratch/s11j_sw1/sweep.log`):
- blade_strike 2-3, the drawn bone blade: no lift of the forward blade passes both checks. s11h chain
  (`scratch/s11h_gate.out`, `s11h_bl<v>/sweep.log`): `blift` 0.15 / 0.25 / 0.35 / 0.4 gave upright-FAIL set frames 0 / 1 / 1 / 2
  and strut-FAIL set frames 10 / 10 / 10 / 9 (the 8 overwatch frames + blade 2 / 3, facings 1-2); 0.5 stands over the hood
  seen from behind (facing 5), 0.0 lands its tip on the shin line (facings 1-2). s11j probed 16 variants: swept level across
  the chest (`bdv` (0.3, -1, 0.1..0.35), (0, -1, 0.2), (0.5, -1, 0.2)): strut FAIL in facings 1-3 in every variant
  (tip 0.12-0.48 m over the ground line) and upright FAIL in facing 7 when raised; the cock-pose arm (`la` [0.5, 0.75,
  1.9]): upright FAIL facing 5. Reverse grip, back along the left forearm (as the Shade): strut 0 and upright 0 in frames 2
  and 3, all 8 facings. Applied: new keys `bdv` (drawn-blade direction, body-yaw frame) and `bdlf` (x the left forearm
  line) in `build()`; blade_strike 2-3 `bdv` (-0.3, 0, 0.3), `bdlf` -1 (const BDV23; s11h's const BL23 removed, its
  `blift` in frames 2-3 is unused). Same blade, same hand. ORCH default (builder).

Result (final sweep JSON, 42 set frames x 8 facings, FX on, HD off, DENS 1): 3D horn 0; upright geometry FAIL 0 set frames
(was 26); strut FAIL 8 set frames = overwatch_shot 0-7 (facings 0-2, rifle; flagged below); strut WARN 15 set entries;
screen horn 4 set frames, all FX (rail_shot 3-4 facing 5 part 19, overwatch_shot 4 part 20 and 5 part 21 facing 5; each
part lies past the K.FX = false build's part count, `upright_fx` in the JSON); the stone block no longer appears. Yaw
equivariance 0.0 m. Worst upright entry overall is the CONCEPT pose cloak_crouch (tail, facing 1, +1.23 m): concept poses
are not sprite sets and are untouched. Verify: `VERIFY viper_marksman PASS checks=179` (`-verify.log`, exit 0).

## Sprite-stage changes (s11k, M8; review r8m F1, `reviews/m8/viper_marksman-rr.md`) and why
- F1 (REJECT): cloak_crouch facing 0 frames 1-3 (frame 3 held for the whole defense state): the rifle STOCK pointed at the
  camera and ran under the body as a thin dark stroke ~1 m below the feet line at 1x (third leg / prop). The sweep missed
  it: its strut test was grip -> muzzle only.
- Sweep: `/home/claude/vh18/v2/scratch/s11k_sweep.gd` = s11g_sweep.gd + segment `rifle_stock` (grip -> butt plate centre,
  x -0.83 in the scaled gun frame of `VL.rail_rifle2` / `stock2`), thresholds unchanged; per frame `ends` (muzzle / butt
  height above the ground contact line per facing, info). Baseline on the s11j model (`scratch/s11k_base/`): stock strut
  FAIL in 9 set frames, 21 entries: cloak_crouch 1-3 (facings 0, 1, 7; butt -0.65 / -1.03 / -1.13 m in facing 0),
  blade_strike 0-4 (facings 0, 1, 7; butt -0.35 .. +0.45 m) and death 1 (facing 0, +0.08 m), all the same "low across the
  body" hold (cd (-0.6, -1, 0.35)).
- Fix (move / angle only; same rifle, same hand, no feature added or removed): the rifle is PULLED BACK ALONG THE BODY:
  butt forward-up at the chest, barrel trailing back-left and down under the cloak toward the tail. The rifle direction is
  set outright (body-yaw frame, azimuth / elevation in degrees; `cdw` 60 makes d follow `cd`).
  cloak_crouch 1-3: `ra` [2.6, 0.2, 2.8] (right arm folds the grip up to the chest: grip 0.55 m ahead of the pivot at
  1.36 m, was 1.15 m ahead at 0.47 m, where in facing 0 the grip itself projected 0.55 m under the ground line), rifle
  az 195 el -20. blade_strike 0-4: `ra` [0.4, 0.2, 1.8] (right arm tucked in), rifle az 180 el -15 (frames 0-2) / az 200
  el -15 (frames 3-4). death 1: rifle az 190 el -20 (direction only).
- Options not taken, with evidence: (a) rifle laid on the ground beside the crouch (panel 4): any rifle end at the ground
  line is a strut FAIL by the rule in the facing it points at (the rule's only exemption is the `fall` >= 0.3 LYING case),
  so it cannot pass "strut in all 8 facings". (b) upright-low against the chest: the rifle is 2.5 m long (sc 0.96) and the
  crouched hood top is only 1.26 m (facing 0) .. 2.95 m (facing 5) above the ground line on screen; light search
  `scratch/s11k_lite.gd`, `s11k_p3.log` / `s11k_p5.log` (96 arm settings x 468 directions): every strut-passing steep
  rifle rose over the hood in the head column in some facing. Direction-only changes (arm as s11j): `s11k_p1.log`
  (96 directions + 5 two-hand tilts, frames 1-3): none passes (grip too low and too far forward when crouched).
- Search and checks: `scratch/s11k_lite.gd` (analytic, one build per arm setting), `s11k_p6.log` (271 settings pass
  frames 1-3); full checks with `scratch/s11k_probe.gd` (s11j probe on the s11k functions): `s11k_p7.log`, `s11k_p9.log`,
  `s11k_p10.log` (chosen settings: strut 0 incl. stock, upright 0, 3D horn 0, screen horn 0 on every changed frame).

Per facing, cloak_crouch 3 (held frame), height above the ground contact line, metres (sweep JSON `ends`):

| facing | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| butt before (s11j) | -1.13 | -0.15 | 0.47 | 1.46 | 1.78 | 1.14 | 0.58 | -0.51 |
| butt after (s11k) | 0.60 | 1.07 | 1.49 | 2.26 | 2.65 | 2.51 | 2.15 | 1.28 |
| muzzle before | 0.81 | 0.51 | 0.54 | 0.78 | 1.11 | 1.76 | 1.78 | 1.45 |
| muzzle after | 1.05 | 1.44 | 1.42 | 1.13 | 0.66 | 0.61 | 0.69 | 0.88 |

Frames 1 / 2 after: butt min 0.92 / 0.67 m, muzzle min 0.83 / 0.66 m (facings 0 and 5). blade_strike 0-4 after: butt
min 0.67-0.97 m (facing 0 or 1), muzzle min 0.90-1.42 m; death 1 after: butt 0.60, muzzle 0.59 m. 1x sheet, lowest opaque
pixel (pivot y 66): cloak_crouch facing 0 frames 1-3 y 68 / 69 / 69 (r8m measured 71 / - / 76 before; frame 0: 69).

Result (final sweep `evidence/m8/viper_marksman-sweep.json`, s11k_sweep.gd, 42 set frames x 8 facings): stock strut FAIL
0 (all 47 frames incl. concept poses); strut FAIL 8 set frames = overwatch_shot 0-7 facings 0-2, rifle (accepted by r8m,
item 2); screen horn 4 set frames = the same FX beams (rail_shot 3-4, overwatch_shot 4-5, facing 5; r8m item 5); upright
geometry FAIL 0; 3D horn 0; strut WARN 36 entries over all 47 frames (35 before); yaw equivariance 0.0 m. Verify:
`VERIFY viper_marksman PASS checks=179`, exit 0 (`evidence/m8/viper_marksman-verify.log`).

What s11k saw on `/home/claude/vh18/v2/scratch/s11k_m_crouch_2x_r0-7.png` (@2x, cloak_crouch facings 0-7, frames 0-3,
composite scale), looking for a stock or muzzle below the feet line and a rifle standing above the hood: facing 0 frames
1-3 a compact crouched mass with a flat lower edge, no stroke under the body; no facing has a part below the feet line
caused by the rifle; nothing stands above the hood / cloak top in any facing; facings 5-6 frames 1-3 the butt shows as a
short slanted bar at the right shoulder, level with the hood, not upright; facings 3 and 7 the rifle is a long bar running
back along the body. NOT read: `scratch/s11k_m_blade_2x_r0-7.png` and `scratch/s11k_m_1x_x2.png` (made, not viewed).

## Flagged for ORCH / reviewer (false-positive candidates, builder judgement only)
- overwatch_shot frames 0-7, facings 0-2, rifle strut FAIL (tip 0.45 m below to 0.14 m above the ground line): the
  kneeling sniper's level rifle rests on its bipod on the stone block and points at the camera, so the barrel projects
  over the block, not past the legs. Crop: `/home/claude/vh18/v2/scratch/s11b_m_overwatch_strut_crop.png`; current build
  (s11j): `/home/claude/vh18/v2/scratch/s11j_m_over_strut_r012.png` (@2x, facings 0-2, frames 0-7). Any level 2 m
  barrel at kneeling height reaches the ground line in the facing it points at; raising it 27 degrees (the rule's
  exemption) lifts the barrel over the hood in the facing away.

## Known weaknesses
- Upright-rifle read (s11b) FIXED by s11e (above). What s11e saw on the @2x composites
  `/home/claude/vh18/v2/scratch/s11e_m_blade_r0-7.png` and `s11e_m_crouch_r0-7.png` (facings 0-7, all frames; read at
  composite scale, not zoomed), looking for an upright stick over or beside the hood and a strut / extra leg:
  facing 3 blade_strike 0-4 and cloak_crouch 1-3 show the rifle as a near-level dark bar out to the side at chest / hip
  height, no stick over the hood. Residue for the reviewer: (1) blade_strike frame 3, facing 0: the swayed tail (-2.5)
  curls up at the left of the body to about hood height (outside the head column; screen-horn passes); facings 1-2 it
  runs out long and level. (2) cloak_crouch 1-3 facing 0 (and blade_strike 1 facings 0 / 7 by probe): crouched, the
  rifle crosses the front of the body as a steep diagonal bar (30 degrees from vertical) whose low end (the stock,
  toward the camera) reaches about 1 m under the knee line on screen (probe `kn`); the strut check passes (it tests
  grip to muzzle). (3) blade_strike 0-1 and 5, facing 4: a thin stick rises up-left at the shoulder (drawn blade or the
  carry rifle; not identified at composite scale). Impact bursts sit over the hood in blade_strike 3 facings 5-7 (FX).
- s11h + s11j status of the s11e residue above: (1) the blade_strike 3 tail curl is gone (sway removed, tail carried low);
  (3) the facing-4 stick is identified (s11h section). (2) is NOT fixed: CLOAK_CROUCH RIFLE RESIDUE. Crouched, frames 1-3
  facing 0, the one-handed rifle crosses the front of the body as a steep diagonal bar, stock toward the camera reaching
  about 0.9-1.0 m under the knee line on screen. s11h probed the `cd` directions (`scratch/s11h_p1e.log`): flatter
  variants (z 0.15 / 0.0, (-0.3, -1, 0.2), (0, -1, 0.2)) all give rifle strut FAILs in facings 1-3 (tip 0.0-0.4 m over the
  ground line); the passing ones ((-1, -1, 0.2), (-1, -0.6, 0.15)) are steeper in facing 0; best stock depth -0.89 m vs
  -1.00 m. Left as s11e for the reviewer.
- What s11j saw on the @2x composites `/home/claude/vh18/v2/scratch/s11j_m_blade_r0-7.png`, `s11j_m_crouch_r0-7.png`,
  `s11j_m_over_r0-7.png` (all facings, all frames, composite scale) and `s11j_m_blade_f23_x2.png` (blade_strike 2-3, x2),
  looking for an upright stick over or beside the hood, the tail or rifle standing near the hood, and a strut / extra
  leg: blade_strike: no stick over the hood in any facing; the tail runs level or back in every frame; the swing trail
  (FX) arcs at chest / hip height in frames 2-3, and in facing 7 frame 3 its streaks rise at the right of the head toward
  the hood top (FX); facing 4 frames 0-1 a thin slanted stick up-left at the shoulder (the drawn blade, s11h); no part
  reaches down to the feet. In frames 2-3 the reverse-grip blade is not distinguishable from the arm at this scale (the
  venom trail carries the slash read). cloak_crouch: facing 0 frames 1-3 the diagonal rifle bar (residue above); facing 4
  frame 0 a short slanted muzzle up-left at the shoulder (slant, beside the hood, not over it); tail level or behind;
  no stick over the hood. overwatch_shot: facings 0-2 the level rifle points at the camera and lies over the stone block
  (the 8 strut FAIL frames); facing 5 frames 4-5 the beam FX rises up-right above the hood; the frame-7 block is low.
- The rail beams FX (2.4 m) rise diagonally above the hood on screen in facing 5 (rail_shot 3-4, overwatch 4-5): now
  counted by the seq 340 rule; see the FX ledger above.
- The beams are short (2.4 m) to fit a 140 x 100 cell; the long shot itself should come from an in-game projectile/beam
  effect (ORCH default (builder), not decided by the owner).
- The two-hand carry is now muzzle-up instead of the approved low ready; the concept poses keep low ready.
- Strut WARN residue (below the knee line, not near the ground line): 15 set entries (sweep JSON, s11j; 24 at s11e).

- s11k: CLOAK_CROUCH RIFLE RESIDUE above is FIXED (s11k section). New weaknesses from the fix: (1) in cloak_crouch
  facings 0-1 the rifle trails behind the body and is mostly hidden by the body and cloak at composite scale, so the
  defense frame barely shows the rifle from the front; approved panel 4 shows a thick rifle diagonal to the ground beside
  the feet: a departure, forced by the strut rule (option (a) above). (2) The crouch right arm is folded hard
  (`ra` [2.6, 0.2, 2.8]) to hold the grip at the chest; not judged at 1x. (3) 1x facings 5-6 cloak_crouch 1-3 the lowest
  opaque pixel is y 70-73 (pivot 66); the sweep puts the muzzle >= 0.61 m and the butt >= 2.15 m above the ground line
  there, so it is not the rifle; inferred to be the low-carried tail (s11h `tail_el`), not confirmed visually.
- Strut WARN residue: 36 entries over all 47 frames (s11k sweep JSON; the 15 above was a set-frame count from s11j).

Files: `tools/art/g18_vh2_viper_marksman.gd` (model by b7; s11: recover-frame arc/hit; s11b: CELL/PIV, `tilt`/`sheath`/
`blift` keys, sets() fixes; s11e: sets() pose keys in blade_strike 0-5 and cloak_crouch 1-3; s11h: `tail_el` / `rock_hz` keys and sets() fixes; s11j:
`bdv` / `bdlf` keys, blade_strike 2-3 reverse grip; s11k: sets() rifle hold in cloak_crouch 1-3, blade_strike 0-4, death 1), `tools/art/g18_vh2_viper_lib.gd` (unchanged by s11b, s11e, s11h, s11j, s11k), `docs/g19/vhessar_v2/viper_marksman/` (sheets
1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).
