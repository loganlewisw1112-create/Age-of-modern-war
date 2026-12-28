# Viper Breacher (Vhessar v2, infantry, M8 Viper caste)

The assault warrior of the Viper special-forces caste, 3.0 m (shot list size_m), heavy assault build (bulk 1.25).
Owner-approved concept sheet `/home/claude/vh18/v2/sheets/viper_breacher_m8_concept.png` (approved 2026-12-11, 03:32 gun
direction + 08:37 "approve the rest"). Traces to: WQ0/WQ1 ("a, b, c + an assault one"), WQ1 a + b + c (special-forces power
armour, hunter camo cloak and bone blades, ornate bronze-black war-guard finish), WQ2 (the armoured blade-hood as caste
mark, NO horns; advanced guns: the MK3 plasma shotgun, owner 03:32 "the guns could be wayyyy better designed"), WQ3 ("b
and c": a bone glaive for every warrior; the assault warrior uses a plasma shotgun and breaching charges). Shot list:
plasma shotgun, breaching charges, bone glaive. Body: the shared predator kit (Q1 Q2 Q9: green scaled digitigrade
serpent-predator, tail, forked tongue, fangs). Model by b9 (M8 concept stage); M8 sprite stage by s12b: pose keys in
`sets()`, optional pose keys in `build()` (no-ops unless a sprite set gives them) and the cell. `poses()` (the approved
concept poses) is unchanged.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing bob, the blade-hood breathes (flare 0.32..0.44), tongue flicks, head turns, tail sways low; MK3 plasma shotgun carried two-handed (right claw on the grip, left on the pump), glaive slung across the lower back |
| walk | move | 8 | 10 | yes | heavy assault walk on the gait phase (ph = j/8, stride 0.95 m), bob, tail sway, tongue tasting, shotgun carried two-handed |
| shotgun_blast | attack | 6 | 10 | no | shoulders it (hood flares, drum glows = wind-up), blast (flash + a cone of six plasma pellets and a core bolt), recoil (wider spread), racks the pump, recover |
| glaive_strike | attack | 6 | 10 | no | the glaive comes off the back into the left claw (shotgun held low across the body in the right); cocked back to the back-right (wind-up, hood fully flared, jaws wide); level sweep at chest height round the right with a venom-light trail; impact at the front-right with a burst; follow-through; recover to the two-hand carry |
| breach_charge | signature | 8 | 9 | no | pulls a breaching charge from the belt; kneels and sets it (arming ring glows); stands back crouched; blast and blast cloud at the target 2 m out; charges through the breach shotgun-first; recover |
| glaive_guard | defense | 4 | 8 | no (holds) | the glaive comes across the body as a parry bar at chest height, shotgun braced at the hip; holds the last frame |
| death | death | 6 | 8 | no | blown back, knees buckle, falls; the arms flop out to the ground, the shotgun slips out to the right; runes fade |

Parts: predator body (digitigrade legs, banded tail, keel chest), viper head with fangs and forked tongue, the ARMOURED
BLADE-HOOD (shingled bronze-edged black lames, vh 1.28 x 0.82, widened 1.12 x 1.06 at 1x by the shared viper lib), skull
lames lying flat (no horns), serpent-forged power armour in the war-guard finish, short hunter camo cloak with the team
band, breaching-charge rig on the war-belt (3 charges, 2 after one is drawn), MK3 plasma shotgun (drum, coil cage, pump,
brake; VL.plasma_shotgun3, scale 0.76), short-hafted bone glaive with the pry-hook (left claw, or slung across the lower
back), breaching charge in the left claw (arming ring when armed). FX (FX pass only): muzzle flash, plasma pellets and
bolt, venom swing arc, impact burst, breach blast and blast cloud, grit/dust. The concept-sheet gate prop is concept-only
(no set uses `gate`).

Cell 116 x 90 at 1x (232 x 180 @2x), pivot (54, 60). b9's 100 x 86 / (46, 60) clipped the shotgun_blast 3 pellets
(facing 3) and the breach_charge 5 blast (facings 2, 3, 4, 7) by 1-3 px at the left / right border in s12b's first verify
run (`FAIL ... no clipped cells`, 1x and @2x).

## Sprite-stage changes (s12b; M8) and why
Evidence: `/home/claude/vh18/v2/evidence/m8/viper_breacher-sweep.json` (+ `-sweep.log`; every frame of every set and the 6
concept poses, 8 facings, FX on, HD off, DENS 1; tool `/home/claude/vh18/v2/scratch/s12b_sweep.gd` = s12_sweep.gd (s11g:
3D horn, ORCH seq 340 screen horn, seq 518 upright-near-head, strut; s12 --var probe mode) + Breacher segments (shotgun
grip -> muzzle, glaive base -> tip and base -> butt, charge in the claw); thresholds unchanged), `-build.log`,
`-guard.log`, `-verify.log`. Pre-fix baseline with the same tool: `/home/claude/vh18/v2/scratch/s12b_base/viper_breacher-sweep.json`.
Probes: `scratch/s12b_v1.log` .. `s12b_v5.log` (inputs `s12b_v*.json`); iteration sweep `scratch/s12b_it1/`. Summary
script `scratch/s12b_an.py`. Pre-edit copy of the unit file: `scratch/s12b_pre/g18_vh2_viper_breacher.gd`.
- Baseline (42 set frames): 3D horn 0; screen horn 16 frames; upright-near-head geometry 19 frames (the kit tail beside
  the hood in facings 0-1 in shotgun_blast, glaive_strike and breach_charge (up to 0.95 m above the hood-top line); the
  in-claw glaive (part 17) standing over the hood seen from behind in glaive_strike 0-4 (facings 5-7) and glaive_guard 0-3
  (facing 4, up to 0.61 m); the shotgun / arms after the back-fall in death 4-5 (facings 3-4, up to 1.44 m)); strut FAIL
  38 frames (the neutral carry's muzzle on the ground line in facings 0-1 in idle / walk; the slung glaive hanging with its
  tip in the ground band in facings 5-7 in almost every set; the one-handed shotgun pointing forward-down, below the ground
  line in facings 0-2 and 7 in glaive_strike and breach_charge 0-2; the charge in the claw in facings 1-2 while kneeling).
- Now (42 set frames): 3D horn 0; upright-near-head geometry 0 frames; strut FAIL 0 frames (48 WARN entries, every one
  >= 0.51 m above the ground line); screen horn 4 frames, all FX parts (below); yaw equivariance 0.0 m.
- Tail (every set but death): carried low by pitch, `tail_el` -0.2 (VL.tail_carry, the s11g Tactician / s12 Shade fix).
  Same tail, same sway. ORCH default (builder).
- Neutral carry (idle, walk and every frame mixed from it): `aim` (1, -0.12, 0.1) (was -0.32 in `poses()`; probe v1:
  -0.1 still left the muzzle 0.47 m above the ground line in walk 6 facing 1). The arms are re-solved onto grip and pump.
- Slung glaive: new key `sling` (head rise, as the s11b Heavy): 0.25 (idle, walk, shotgun_blast, death), 0.1
  (glaive_strike 5), 0.0 (breach_charge 0-3, 7), -0.1 (breach_charge 4-6). Hanging (-0.4) its tip was a strut in facings
  5-7; at 0.25 in the kneel and lunge frames it rose over the hood seen from facing 1 (probes v2, v3).
- glaive_strike 0-4 (as the s11f Heavy, review F1): the glaive is carried LEVEL at chest height (new key `gdir`, body
  frame; left claw `la` [0.5, 0.75, 1.9]): drawn off the back (frame 0: back-right, rise 0.2), cocked back-right (1),
  swept through the right (2, arc 1.5..2.4 rad) to the front-right (3: 60 degrees right of forward, rise 0.1, impact burst,
  arc 1.0..2.4 rad), follow-through (4: 70 degrees right). The one-handed shotgun is held low across the body, muzzle to
  the left (`cd` (-0.3, -1, 0.3), `cdw` 4; was forward-down: up to 0.84 m BELOW the ground line in facing 0). `neck` and
  `lean` 0 in frames 0-5 (was 0.4 / 0.3): with the head that low a body part (VL.body part 7) rose 0.08-0.19 m over the
  hood seen from facings 0-2 (probe v3, `n0l0`). The frame-3 direction 45 degrees right put the glaive tip 0.42 m above the
  ground line in facing 1 (probe v1); 60 degrees right clears it.
- breach_charge: frame 0 shotgun across the body (`cd` (-0.3, -1, 0.3), `cdw` 4); frames 1-2 (`cd` (-0.3, -1, 0.5)) the
  charge is set higher: frame 1 `la` [0.9, 0.05, 1.2] (was 0.8), frame 2 `la` [1.3, 0.4, 0.6] with `kneel` 0.35 (was
  [1.3, 0.5, 0.3], kneel 0.7: the charge reached the ground band in facings 1-2 and the slung glaive in facing 7; raising
  the claw more stood the left arm over the hood seen from behind, facing 6; probe v4). Frames 4-6 aim (1, -0.15, 0.25)
  (was -0.12: the muzzle reached the ground band in facings 0-1).
- glaive_guard: the parry bar is turned back and near level, `gd` (-0.25, 1, 0.05) (was (0.25, 1, 0.28): it stood over
  the hood seen from behind, facing 4; dead level (z 0) put frame 0's tip 0.45 m above the ground line in facings 0 and 7,
  iteration sweep `s12b_it1`, probe v5); the hip shotgun's muzzle is lifted (new key `tilt` 0.4; it was a strut in facing 0).
- death: the arms flop out to the ground (end angles [-0.25, 0.9, 0.3], the Tactician / Heavy / Shade fix) and the
  shotgun ends pointing out low to the right (`cd` end (0.2, 1, -0.6), was -0.2: it stood over the hood after the
  back-fall in facings 3-4); `tilt` 0.6 in frames 0-2 (the muzzle reached the ground band in facings 0-2 while standing).

ORCH defaults (builder): all the s12b changes above; the cell; fps values and set timing from b9; the hood flare is
0.9-1.0 in the wind-up and attack frames.

## Known weaknesses
- FX screen horn (ORCH ledger seq 365: the reviewer decides by crop), all on FX parts: shotgun_blast 2-3, facing 5: the
  muzzle flash / pellet cone / core bolt 0.38-1.11 m above the hood-top line, 2.4-3.3 m from the head (the shot seen from
  behind, flying away); breach_charge 4-5: the breach blast and blast cloud 2 m out at the target, facings 0, 2, 4-7, up to
  2.28 m above the hood-top line in facing 4 (the explosion behind the Breacher seen from behind). Crops (@2x, facings 0-7):
  `/home/claude/vh18/v2/scratch/s12b_shotgun_blast_r0-7.png`, `s12b_breach_charge_r0-7.png`, composite `s12b_comp_risk.png`.
- breach_charge: the planted charge is small at game size; the approved 3a panel already hid most of it behind the left
  claw (b9 handoff); the plant is now set higher and the kneel is shallower (0.35) than the panel's deep kneel.
- glaive_strike: the sweep runs round the right side (back-right -> right -> front-right), not forward-left; and the
  Breacher stands straighter (neck / lean 0) than the panel; reasons above (same trade as the s11f Heavy).
- glaive_guard: the parry bar is turned 0.25 back from the panel.
- Strut warnings (tip below the knee line, above the 0.5 m ground band): `strut_warn_entries` in the sweep JSON, concept
  poses included. The concept poses in `poses()` are unchanged, so the sweep still reports strut / screen-horn / upright
  entries on them (pose:*), not on any sprite frame.

Files: `tools/art/g18_vh2_viper_breacher.gd` (model by b9; s12b: CELL/PIV, consts AIMN / AIMB / BC2, keys `tail_el`,
`tilt`, `gdir`, `sling`, `r.pidx` part map, sets() fixes), `tools/art/g18_vh2_viper_lib.gd` (unchanged by s12b),
`docs/g19/vhessar_v2/viper_breacher/` (sheets 1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).
