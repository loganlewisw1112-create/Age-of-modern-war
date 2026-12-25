# Viper Heavy (Vhessar v2, infantry, M8 Viper caste)

The heavy-firepower warrior of the Viper special-forces caste, 3.1 m (shot list size_m), the bulkiest Viper (bulk 1.3).
Owner-approved concept sheet `/home/claude/vh18/v2/sheets/viper_heavy_m8_concept.png` (approved 2026-12-11, 03:32 gun
direction + 08:37 "approve the rest"). Traces to: WQ0 ("one with heavy firepower"), WQ1 a + b + c (special-forces power
armour, hunter camo cloak and bone blades, ornate bronze-black war-guard finish), WQ2 (the armoured blade-hood as caste
mark, NO horns; advanced guns, owner 03:32 "guns wayyy better": the MK2 rotary plasma cannon and the missile pod), WQ3
(every warrior carries a bone weapon: the bone glaive). Shot list: rotary plasma cannon, shoulder missile pod, bone
glaive. Body: the shared predator kit (Q1 Q2 Q9: green scaled digitigrade serpent-predator, tail, forked tongue, fangs).
Model by b7 (M8 concept stage); M8 sprite stage by s11b, s11c, s11d and s11f: only pose keys in `sets()`, optional pose keys in
`build()` (no-ops unless a sprite set gives them) and the cell (listed below). `poses()` (the approved concept poses) is
unchanged.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing bob, the blade-hood breathes (flare 0.32..0.44), tongue flicks, head turns, tail sways, the barrels creep round; cannon at a high port in both hands (left claw on the top carry handle) |
| walk | move | 8 | 9 | yes | heavy stalking walk on the gait phase (ph = j/8, stride 0.9 m), bob, tail sway, tongue tasting, cannon carried two-handed |
| rotary_plasma | attack | 6 | 10 | no | levels the cannon; wind-up: the barrels spin up and the coils glow, hood flares; fires: muzzle flash + three plasma bolts; spin-down, recover |
| glaive_strike | attack | 6 | 10 | no | the cannon goes to the right hand, held low across the body; the bone glaive comes off the back into the left claw and is cocked level across the body at chest height (wind-up, hood fully flared, jaws wide); flat sweep round the right side to the front-right with a venom trail; impact burst at the glaive tip; follow-through; recover to the two-hand carry, glaive slung |
| missile_pod | signature | 8 | 9 | no | braces low; the pod hatch swings open (wind-up); launch flash; six missiles climb and fan out (3.2 / 3.6 m); two venom blasts 2.6 m ahead; the hatch closes, recover |
| brace | defense | 4 | 8 | no (holds) | plants wide and low behind the fully flared blade-hood, cannon levelled; holds the last frame |
| death | death | 6 | 8 | no | hit recoil (hood snaps wide), stagger (the cannon is flung up and out in one hand), knees buckle, falls back; the arms flop out to the ground, the cannon lies to the side; runes and eyes fade |

Parts: predator body (digitigrade legs, banded tail, keel chest), viper head with fangs and forked tongue, the ARMOURED
BLADE-HOOD (shingled bronze-edged black lames, bronze blade edge, crown band, rune band; widened at 1x by the shared viper
lib), skull lames lying flat (no horns), serpent-forged power armour in the war-guard finish, short hunter camo cloak in
strips with the team band, shoulder missile pod (MK2 pod: venom-glass warheads, hinged armour hatch, team-enamel side
panels) on a bronze strut behind the right shoulder, MK2 rotary plasma cannon (rear grip in the right claw, top carry
handle for the left claw, twin coil packs, side cell, feed cable to the back), bone glaive (in the left claw, or slung
near level across the lower back). Team colour: pauldron caps, tassets, cloak band, pod side panels. FX (FX pass only):
muzzle flash, plasma bolts, launch flash, missiles in flight, venom blasts, venom swing trail, impact burst, grit.

Cell 152 x 116 at 1x (304 x 232 @2x), pivot (76, 82). b7's 104 x 88 / (46, 62) had no room for the
missiles in flight and the strikes (s11c probe extents: up to 72 px left/right, 76 px up, 31 px down from the pivot).

## Sprite-stage changes (s11b, s11c, s11d, s11f; M8) and why
Evidence: `/home/claude/vh18/v2/evidence/m8/viper_heavy-sweep.json` (+ `-sweep.log`; every frame of every set and the 5
concept poses, 8 facings, FX on, HD off, DENS 1; tool `/home/claude/vh18/v2/scratch/s11c_sweep.gd` = the s11 sweep with
the ORCH board seq 340 screen-horn rule, thresholds unchanged), `-build.log`, `-guard.log`, `-verify.log`. Pre-fix data
under the same rule: `/home/claude/vh18/v2/scratch/s11c_pre/viper_heavy-sweep.json` (42 set frames: 3D horn 1, screen
horn 42, strut FAIL 38). Now: 42 set frames, 3D horn 0, screen horn 0, strut FAIL 0, yaw equivariance 0.0 m.
Optional pose keys in `build()` (sprite sets only): `pod` (moves the pod mount, s11b), `glift` (raises the in-claw glaive
head, s11b), `sling` (head rise of the slung glaive, s11b), `reach` (bolt spacing, s11c), `mspl` (missile path splay to
the right, s11c), `bside` (blast side offset, s11c, unused by `sets()`), `gyaw` (turns the in-claw glaive head to the
left, s11d; no longer used by `sets()` since s11f), `gdir` (sets the in-claw glaive direction in the body frame, s11f).
- Screen horn, pod (every set): the pod mount sits lower and further forward on its strut (`pod` (0.3, 0.1, -0.45);
  glaive_strike 0.13 lower again): it rose above the blade-hood on screen in facing 1. Same pod, same strut. ORCH default
  (builder).
- Strut read, two-hand carry (idle, walk, transitions): level, the cannon projected down past the feet in facings 0-1.
  The support arm is raised (`la` [0.76, -0.9, 0.79]); the cannon follows the claw on the carry handle to a high port.
- Strut read, slung glaive: hanging, its head read as a strut at the right hip in facings 6-7; it now lies near level
  across the lower back (`sling` 0.25; 0.1 in missile_pod and brace).
- rotary_plasma: aim 0.18 up (`la` [0.72, -0.82, 0.79]; level, the barrels projected onto the feet in facings 0-1);
  bolts pulled in (`reach` 0.45: the far bolts rose over the hood on screen seen from behind, facing 5, and left the cell).
- missile_pod: `la` [0.8, -0.9, 0.88]; the missiles fan out to the right (`mspl` 0.8) and fly 3.2 / 3.6 m in frames 3-4
  (at 2.2 m they crossed the crown, 3D horn; straight ahead they rose through the head column seen from behind); the
  blasts land 2.6 m out (9-10 m needed a 300 px cell and rose far over the hood on screen in facing 5).
- glaive_strike (s11c): one-handed, the cannon is held forward and steeply up at the right (`cd` (0.8, 0.2, 0.8) in
  frames 0-2, (0.6, 0.5, 0.8) in 3-4, `cdw` 4; hanging muzzle-down it read as a strut, pointed out to the right it rose
  over the hood in facings 3-4); the sweep arc is smaller and lower ([-1.7, 0.7, "h", 1.4, 0.9]), the impact burst
  smaller (0.2); the neck reaches less and the body leans less (neck 0.4 -> 0.2, lean 0.3 -> 0.12, tail 0.3): with the
  head that low the pod and the top of the back rose over the hood in facings 1-2. Frame 5 returns to the two-hand carry
  with the glaive slung (the mixed arc lost its "h" and raised a `String()` error; s11).
- glaive_strike (s11d): pointing forward-up, the glaive in the left claw stood as a vertical pole straight above the hood
  seen from behind (facings 5-6, frames 0-4; s11c sweep: part 19 +0.6..+1.5 m, impact burst +1.6 m). Frames 0-4 now turn
  the glaive head out to the left (`gyaw` 1.3 / 1.3 / 0.3 / 1.8 / 1.0) with `glift` 0.2 / 0.1 / 0.4 / 0.3 / 0.5. Chosen
  in four probe grids (`/home/claude/vh18/v2/scratch/s11d_g1.log` .. `s11d_g4.log`, tool `scratch/s11d_probe.gd` =
  s11c_probe.gd + a glaive screen-tilt print): per frame, of the settings with no screen-horn hit and no strut FAIL, the
  one with the largest screen tilt of the glaive in facings 5-7. Same glaive, same claw. ORCH default (builder).
  Superseded by s11f (next item): review r8c REJECTed it (F1).
- glaive_strike (s11f; review `/home/claude/vh18/v2/reviews/m8/viper_heavy.md` F1 REJECT and F2): raised and turned out,
  the glaive still stood as one upright spike above the hood seen from behind (facing 6 frames 0, 1, 2, 4; facing 5
  frame 2; facing 7 frames 0, 1, 3, 4; 18-36 degrees from vertical, tip 1.3-2.0 m above the head), and the one-handed
  cannon, raised steeply at the right, framed the hood with it (facing 5). The approved GLAIVE STRIKE panel holds the
  glaive level in a flat sweep. Frames 0-4 now carry the glaive LEVEL at chest height (`gdir`; the left claw at `la`
  [0.5, 0.75, 1.9], 1.8-2.1 m up): drawn off the back (frame 0: back-right, rising 0.2), cocked back across the body
  (1: back-right, 0.15), swept round through the right (2) to the front-right (3: 45 degrees right of forward, impact
  burst at the tip; the swing trail now follows the blade, arc 0.7..2.4 rad, was -1.7..0.7), follow-through (4: 70
  degrees right of forward). The one-handed cannon is held low across the body, muzzle to the left (`cd`
  (-0.3, -1, 0.3), `cdw` 4; was forward and steeply up). Frame 5: the slung glaive's head rise 0.25 -> 0.1 (as in
  missile_pod and brace; at 0.25 its head reached the hood-top line in facing 2). Why the sweep runs on the right: a
  level glaive pointing forward or to the left either rose over the hood seen from behind or reached the ground line
  seen from the front, for every claw position tried (probe grids `scratch/s11f_p2.log`, `s11f_p3.log`; forward:
  screen-horn hits in facings 5-6 and strut FAIL in facings 0-2). Chosen in `scratch/s11f_p1.log` .. `s11f_p5.log`
  (tool `scratch/s11f_probe.gd` = s11d_probe.gd + per facing: the highest glaive and cannon point against the
  body-only hood-top line, the glaive's lowest point against the knee line; summaries `s11f_score.py`, `s11f_fsum.py`).
  Final frames 0-4 (`s11f_p5.log`): no screen-horn hit, no strut FAIL, no glaive strut entry; in every facing the
  highest glaive point is 0.15 m or more below the hood-top line (0.17 m or more in facings 4-7); the cannon in
  facings 4-7 is 1.0 m or more below it (facing 5: 71-73 degrees from vertical). Same glaive, same claw, same cannon.
  ORCH default (builder).
- death: the arms flop out to the ground (the Tactician / Marksman fix: end angles [-0.25, 0.9, 0.3]) instead of holding
  the cannon up after the back-fall (it rose over the hood on screen, facing 4); in frame 1 the cannon is flung up and
  out to the right (`cd` (-0.3, 1, 0.7), `cdw` 4).

ORCH defaults (builder): all the sprite-stage changes above; fps values and set timing from b7; the hood flare is 0.9-1.0
in the wind-up and firing frames.

## s11i pass (M8, ORCH sweep.gap2 upright-near-head check, board seq 560)
The new check (`/home/claude/vh18/v2/scratch/s11g_sweep.gd`, upright()) flagged 11 set frames after review r8f had
accepted the unit (`scratch/s11g_final/viper_heavy-sweep.json`). Fixes move or angle parts only; no threshold changed.
- Tail (part 2), missile_pod 0-6 and glaive_strike 3-4: stood upright +0.10..+0.34 m beside the hood in facings 0-1
  (13-38 deg). `build()` now takes the optional key `tail_el` (n0 = S.size() before VL.body, then `VL.tail_carry`, as on
  the Tactician / Shade); every glaive_strike and missile_pod frame carries the tail at chord elevation TEL = -0.2 rad
  (natural el0 was +0.12..+0.14 in glaive_strike, +0.19..+0.36 in missile_pod; scratch/s11i/final/viper_heavy-sweep.json
  `tail_carry`). Sway unchanged. Concept poses do not set it (sheet unchanged). ORCH default (builder): TEL -0.2, the
  Tactician value.
- rotary_plasma 2 / 4, part 19 (identified with `scratch/s11i_probe.gd`, log `scratch/s11i/p1.log`: the slung bone
  glaive; parts 15 pod, 16 pod strut, 17 cannon, 18 carry handle): head +0.05 m over the hood at a 43 deg slant, facing 2.
  Sling rise 0.25 -> 0.17 (0.1 as in brace / missile_pod made the glaive tip a strut WARN in facings 5-7, iteration
  sweep `scratch/s11i/h1`). After: no positive upright entry in rotary_plasma.
- death 4-5, part 17 (the cannon, flopped out with the right arm): stood +0.08..+0.29 m over the fallen hood at
  22-25 deg in facing 4 (FAIL). The cannon now ends angled down to the ground (death cd end (0.3, 1, 0) -> (0.3, 1, -0.5)).
  After: death 4 clean; death 5 keeps two blob_or_slant entries +0.06 / +0.07 m (not FAIL).
- The glaive_strike look r8f accepted (glaive carried level at chest height, low cross-body cannon) is untouched.

Final sweep `/home/claude/vh18/v2/evidence/m8/viper_heavy-sweep.json` (+ .log), 42 set frames + 5 concept poses:
set upright geo FAIL frames 11 -> 0; set 3D horn 0, set screen horn 0, set strut FAIL 0 (all unchanged). Concept-pose
counts unchanged (horn 1, screen horn 5, strut FAIL 5: poses() is untouched). FX upright entries (set frames) 53 -> 53.
Strut WARN set entries rose by 9: rotary_plasma 0-5 glaive tip facing 6 (1.18-1.28 m above the ground band), death 3
cannon facings 2 / 6 (0.63 / 0.67 m) and death 5 facing 5 (0.51 m).
Crops (@2x, all facings): `scratch/s11i_h_missile_pod_r0-7.png`, `scratch/s11i_h_missile_pod_body_r0-7.png` (frames
0, 1, 2, 6, 7), `scratch/s11i_h_glaive_strike_r0-7.png`. Pipeline: build rc 0, 0 SCRIPT ERROR, guard rc 0, preview rc 0,
`VERIFY viper_heavy PASS checks=179` (`evidence/m8/viper_heavy-verify.log`).

## Known weaknesses
- glaive_strike (s11f): the sweep runs round the right side (back-right -> right -> front-right; impact 45 degrees right
  of forward), not forward-left as in the panel's side view; reason in the s11f item above. Seen as single frames only;
  the preview gif was not viewed.
- glaive_strike facing 7 frames 3-4: the level glaive shows as a short diagonal tan stroke right of the snout, pointing
  down from the claw (127 / 148 degrees from straight up on screen; highest glaive point 0.19 / 0.17 m below the
  hood-top line; probe `scratch/s11f_p5.log`). Facings 5-6 frame 3: a small light-green tick at the right rim of the
  hood, where the impact burst (FX) sits at the glaive tip (glaive 88 degrees from vertical in facing 5, 0.32 m below
  the hood-top line). Reviewer call. Crops: `/home/claude/vh18/v2/scratch/s11f_h_glaive_r4567.png`,
  `s11f_h_glaive_r0123.png` (@2x, frames 0-5), `s11f_h_glaive_r567_f0-4_x2.png` (@2x scaled x2).
- glaive_strike facing 7 frames 0-4: the low cross-body cannon stands near upright on screen in that facing (8-14
  degrees) but beside the hips, 1.0-1.4 m below the hood-top line. Frame 3 facing 2: cannon strut WARN (0.05 m below
  the knee line). Frame 5 facings 5-7: the slung glaive head WARN (0.10-0.31 m below the knee line).
- rotary_plasma facing 5, frames 2-4: the bolt streaks rise up and to the right beside the hood (FX; no sweep hit).
  Facing 0: the bolts run right and slightly down to about knee height (FX; the strut rule checks weapon segments only).
- The concept poses in `poses()` are kept exactly as approved, so the sweep still reports them (pose:missile_pod 3D horn
  0.66 m and screen horn 1.65 m; pose:glaive_strike cannon strut). They are not sprite frames.
- s11i: in glaive_strike facings 5-6 the low-carried tail reaches down to the lower left near the ground line beside
  the feet (crop `scratch/s11i_h_glaive_strike_r0-7.png`); the strut rule checks weapon segments only. Reviewer call.
- s11i: the new strut WARNs listed in the s11i section (glaive tip rotary_plasma facing 6, death cannon).
- Strut warnings (tip below the knee line, above the 0.5 m ground band): 59 entries in the sweep JSON (after s11i; r8k rr2)
  (`strut_warn_entries`), concept poses included.

Files: `tools/art/g18_vh2_viper_heavy.gd` (model by b7; s11b / s11c / s11d / s11f: CELL/PIV, optional pose keys, sets()
fixes), `tools/art/g18_vh2_viper_lib.gd` (unchanged by s11d, s11f and s11i; s11i uses s11g's add-only `VL.tail_carry`), `docs/g19/vhessar_v2/viper_heavy/` (sheets 1x/@2x +
masks, icon, manifest, contact sheet, preview/*.gif).
