# Viper Tactician (Vhessar v2, infantry, M8 Viper caste)

The caste-setting unit of the Viper special-forces warriors, 3.0 m (shot list size_m). Owner-approved concept sheet
`/home/claude/vh18/v2/sheets/viper_tactician_m8_concept.png` (approved 2026-12-11, 03:32 gun direction + 08:37 "approve
the rest"). Traces to: WQ0 (a specialised warrior class: "tactical, some melee"), WQ1 a + b + c (special-forces power
armour, hunter camo cloak and bone blades, ornate bronze-black war-guard finish), WQ2 (the armoured blade-hood as caste
mark, NO horns; "some of them actually need advanced guns": the MK2 bullpup plasma carbine), WQ3 (every warrior carries
a bone blade: the forearm bone blade). Body: the shared predator kit (Q1 Q2 Q9: green scaled digitigrade
serpent-predator, tail, forked tongue, fangs). Model by b7 (M8 concept stage); M8 sprite stage by s11 changed only pose
keys in `sets()`, two optional pose keys in `build()` and the cell (listed below).

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing bob, the blade-hood breathes (flare 0.36..0.48), forked tongue flicks, head turns, tail sways; carbine at low ready in both hands |
| walk | move | 8 | 10 | yes | stalking walk on the gait phase (ph = j/8, stride 0.95 m), bob, tail sway, tongue tasting, carbine carried two-handed |
| carbine_burst | attack | 6 | 10 | no | wind-up: shoulders the carbine, hood flares, sights glow; three plasma bolts with muzzle flash (bolt 0.45 / 1.2 / 0.45 m out); recover |
| blade_strike | attack | 6 | 10 | no | carbine drops to one hand at high ready, arm cocks across the chest and the forearm blade flicks out (wind-up, hood fully flared, jaws wide); flat horizontal slash with a venom trail; impact burst at the blade tip; follow-through (blade folding); recover to two hands |
| grenade_lunge | signature | 8 | 9 | no | plucks a caged venom grenade; coils low with the arm swung behind (wind-up); lunges and hurls it underarm; the grenade climbs and falls with a venom trail; bursts 3.4 m ahead; the burst spreads; recover |
| cover | defense | 4 | 8 | no (holds) | drops to one knee behind the fully flared blade-hood, carbine levelled; holds the last frame |
| death | death | 6 | 8 | no | hit recoil (hood snaps wide), stagger, knees buckle, falls back; the arms flop out to the ground, the carbine slips to one hand and lies beside the body; runes and eyes fade |

Parts: predator body (digitigrade legs, banded tail, keel chest), viper head with fangs and forked tongue, the ARMOURED
BLADE-HOOD (shingled bronze-edged black lames, bronze blade edge on the lower side rims, plain bronze crown band, one
rune band; widened 1.12 x 1.06 at 1x by the shared viper lib), skull lames lying flat (no horns), serpent-forged power
armour in the war-guard finish (bronze-edged plates, sternum sigil, rune lines, bronze war-belt, vented dorsal power
spine), short hunter camo cloak in strips with the team band, grenade rig (3 caged venom grenades on the belt, 2 while
one is in the claw), forearm bone blade on a wrist hinge (left arm), MK2 bullpup plasma carbine (sigil receiver, finned
shroud, glowing coil cage, prong brake, 3-lens optic, caged cell + magazine). Team colour: pauldron caps, tassets, cloak
band. FX (FX pass only): muzzle flash, plasma bolts, venom swing trail, impact burst, thrown grenade + trail, venom
blast, grit.

Cell 120 x 94 at 1x (240 x 188 @2x), pivot (60, 62). b7's 96 x 86 / (46, 60) clipped the carbine bolt (carbine_burst
frame 3, side facings) and the grenade burst (grenade_lunge frames 5-6); s11 widened the cell and pulled those effects in
(below). Measured extents of every frame are in the evidence below.

## Sprite-stage changes (s11, s11f; M8) and why
Evidence: `/home/claude/vh18/v2/evidence/m8/viper_tactician-sweep.json` (3D sweep: every frame of every set, 8 facings,
FX on, HD off, DENS 1; since s11f the tool is `/home/claude/vh18/v2/scratch/s11c_sweep.gd` = the s11 sweep with the
ORCH board seq 340 screen-horn rule, thresholds unchanged), `-sweep.log`, `-build.log`, `-guard.log`, `-verify.log`.
Now (s11f full build): 42 set frames: 3D horn 0, screen horn 3 frames (FX only, below), strut FAIL 8 frames (known
residue, below), yaw equivariance 0.0 m; with the 5 concept poses: 3D horn 1, screen horn 6, strut FAIL 12, 14 strut
warnings (`strut_warn_entries`).
- Screen horn, geometry (s11f, from the s11d probes `/home/claude/vh18/v2/scratch/s11d_t1.log`, `s11d_t2.log`, tool
  `scratch/s11c_probe.gd`): under the seq 340 rule the tail stood up over the hood on screen in facing 1 in
  blade_strike frame 3 (part 2, +0.52 m) and grenade_lunge frames 2-4 (part 2, +0.39 m), and the top of the body did in
  blade_strike frames 4-5 (part 7). Fixes, picked in `s11d_t2.log` (no geometry screen-horn hit and no new strut FAIL):
  blade_strike frame 3 tail -1.0 -> -2.0 and neck 0.2; blade_strike frames 4-5 neck 0.1; grenade_lunge frames 2-4 tail
  -1.2 -> -2.0 and lean 0.4 (the lunge lean tipped the tail up). Pose keys only; same tail, same body. ORCH default
  (builder).
- blade_strike frame 5 (recover): `AL.mix` turned the swing-trail spec `[.., "h", ..]` into a non-string and the build
  raised `Nonexistent 'String' constructor` (the impact burst also lingered). The frame now sets `arc`/`hit` to null.
- Strut read: one-handed (blade_strike, grenade_lunge) the carbine hung muzzle-down, reaching 0.5 m above the ground in
  the slash and -0.03 m (into the ground) in the lunge; in the facings toward the camera it read as a third leg. It is
  now carried at high ready (pose keys `cd` (0.75, 0.1, 0.6) / (0.6, 0.1, 0.8) in the lunge, `cdw` 3.0). The approved
  concept panels 2 and 3 show it hanging; this is an angle change of the same part, not a redesign. ORCH default (builder).
- Strut read: the two-handed carry is tilted up 0.15 (new pose key `tilt`, sprite sets only; the support claw stays
  within about 0.07 m of the fore-grip) so the muzzle no longer projects onto the shins in facing 1.
- Horn read: grenade_lunge frame 3 put the grenade's venom trail 0.03 m above the blade-hood crown within 0.35 m of the
  head (3D check); the release point moved out to 3.2 m. Screen-space: with the body leaning (lunge, slash) the tail rose
  straight behind and stood up over the hood in facing 1 (up to 1.17 m above the crown on screen); the tail now sways
  aside in those frames (pose key `tail` -1.2 / -1.0). The swing trail was lowered 1.25 -> 1.05 (its far side crossed
  over the hood in facing 7).
- death: the arms swung forward as the body fell back, so both arms and the carbine pointed at the sky beside the head
  (an upright stick next to the head in facings 1-4). The arms now flop out to the ground (end angles ra
  [-0.25, 0.9, 0.3], la [-0.25, 0.9, 0.3]) and the carbine lies to the side.
- blade_strike frame 0: the forearm blade starts folded (half-out it pointed at the ground); frame 4 folds it to 0.3.
- grenade_lunge frame 7 (recover) still had the grenade in flight from the mixed pose; cleared.
- carbine_burst: bolt 1.6 -> 1.2 m (frame 3), 0.6 -> 0.45 m (frames 2, 4).
- grenade_lunge: throw (3.8, -0.4, 2.2) -> (3.4, -0.4, 1.3) (frame 4), blast 5.0 m -> 3.4 m, radius 0.7 / 1.0 -> 0.5 / 0.6.

ORCH defaults (builder): all the s11 changes above; fps values and set timing from b7; the hood flare is 1.0 in every
wind-up frame (blade_strike 1, grenade_lunge 1-3) and 0.85-0.9 while aiming.

## s11i pass (M8, ORCH sweep.gap2 upright-near-head check, board seq 560)
Fixes move or angle parts only; no threshold changed. Baseline `/home/claude/vh18/v2/scratch/s11g_final/viper_tactician-sweep.json`.
- carbine_burst 1 / 3: the tail (part 2) stood upright +0.06 m beside the hood in facing 0 (21-31 deg, FAIL). Every
  carbine_burst frame now carries it low by pitch too (`tail_el` TEL -0.2, as blade_strike / grenade_lunge; natural el0
  0.17..0.22 rad). After: no positive upright entry.
- blade_strike 1, part 16 = the forearm blade (build order: body 0-13, cloak 14, grenade rig 15, forearm blade 16,
  carbine 17): +0.13 m over the hood at a 45 deg slant in facing 5 (blob_or_slant, not FAIL). Cocked arm raise
  la[1] 0.75 -> 0.6: now +0.10 m, still a slant. Lowering further to 0.45 made it a NEW screen-horn FAIL (+0.08 m facing 5,
  `scratch/s11i/final_045/`), so 0.6 is kept. ORCH default (builder): 0.6.
- death 5, part 17 = the slipped carbine: +0.06..+0.08 m over the fallen hood in facing 4 (slant). The carbine now ends
  angled down to the ground (cd end (0.3, 1, 0) -> (0.3, 1, -0.5)).
Final sweep `/home/claude/vh18/v2/evidence/m8/viper_tactician-sweep.json` (+ .log), 42 set frames + 5 concept poses:
set upright geo FAIL frames 2 -> 0; set 3D horn 0; set screen horn 3 -> 3 (unchanged
frames); set strut FAIL frames 8 -> 8 (walk 6, blade_strike 2-3, cover 0-3, death 1, as before; r8f accepted blade 2-3);
set FX upright entries 62 -> 62 (grenade flight / venom trail / blast, reviewer ruling per ledger seq 365).
Remaining positive non-FAIL geometry entries (slants): blade_strike[1] [(16, 5, 0.1, 'blob_or_slant')].
Pipeline: build rc 0, 0 SCRIPT ERROR, guard rc 0, preview rc 0 (preview GIFs regenerated), verify in
`evidence/m8/viper_tactician-verify.log`. Crops (@2x, all facings): `scratch/s11i_t_carbine_burst_r0-7.png`,
`scratch/s11i_t_blade_strike_r0-7.png` (NOT read by s11i: budget stop).

## Known weaknesses
- Strut check residue (sweep JSON, status FAIL = tip within 0.5 m of the ground line on screen): blade_strike frames 2-3,
  the forearm blade of the flat slash in facings 1-3 (tip 0.07-0.40 m above the ground line, at 1.6-1.9 m real height);
  cover frames 0-3, the levelled carbine while kneeling in facings 0-2 (0.13-0.41 m); walk frame 6 facing 1 (0.45 m);
  death frame 1 facings 0-1 (0.03-0.09 m, staggering). At @2x the parts overlap the body silhouette; no separate
  leg-like stick was seen in the crops `/home/claude/vh18/v2/scratch/s11_t_strut_crop.png`. Raising them further would
  change the slash plane / aim of the approved poses.
- Screen-space horn residue, K.FX only (ORCH ledger: the reviewer decides by crop): carbine_burst frames 2 and 4,
  facing 5 (facing away): the plasma bolt streak (part 19) ends 0.30 m above the hood-top line on screen under the
  seq 340 rule (0.08 m under the old crown); it is a projectile about 1.9 m from the head (the 3D rule passes).
  blade_strike frame 3, facing 7: the venom swing trail (part 20) reaches 0.15 m above the hood-top line, about 2.0 m
  from the head. @2x crops: `/home/claude/vh18/v2/scratch/s11f_t_fx_carbine_r5_f24.png`,
  `/home/claude/vh18/v2/scratch/s11f_t_fx_blade_r7_f3.png` (not viewed by s11f).
- The carbine is small and dark at @2x (owner-noted weak spot): it reads as a dark bar with a bronze glint and the green
  coil glow, not as a detailed gun. Its design was not changed.
- The concept poses in `poses()` are kept exactly as approved, so the sweep still reports them (pose:blade_strike and
  pose:grenade_lunge hang the carbine; pose:grenade_lunge has the trail hit). They are not sprite frames.

Files: `tools/art/g18_vh2_viper_tactician.gd` (model by b7; s11: CELL/PIV, `tilt` key, sets() fixes; s11f:
pose keys in blade_strike 3-5 and grenade_lunge 2-4), `tools/art/g18_vh2_viper_lib.gd` (unchanged by s11 and s11f), `docs/g19/vhessar_v2/viper_tactician/` (sheets 1x/@2x + masks, icon,
manifest, contact sheet, preview/*.gif).
