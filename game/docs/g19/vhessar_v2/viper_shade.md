# Viper Shade (Vhessar v2, infantry, M8 Viper caste)

The agile assassin of the Viper special-forces caste for deep infiltration and exfiltration, 2.9 m (shot list size_m),
slimmer than the other Vipers (bulk 0.9). Owner-approved concept sheet `/home/claude/vh18/v2/sheets/viper_shade_m8_concept.png`
(approved 2026-12-11, 03:32 gun direction + 08:37 "approve the rest"). Traces to: WQ0 ("one an agile assasin for deep
infil/exfil"), WQ1 a + b + c (special-forces power armour, hunter camo / stealth cloak and bone blades, ornate bronze-black
war-guard finish), WQ2 (the armoured blade-hood as caste mark, NO horns; advanced guns: the MK3 needle pistol), WQ3 (a bone
blade for every warrior: the twin bone blades). Shot list: suppressed needle pistol, twin bone blades, stealth cloak,
grapple line. Body: the shared predator kit (Q1 Q2 Q9: green scaled digitigrade serpent-predator, tail, forked tongue,
fangs). Model by b9 (M8 concept stage); M8 sprite stage by s12: pose keys in `sets()`, optional pose keys in `build()`
(no-ops unless a sprite set gives them) and the cell (listed below). `poses()` (the approved concept poses) is unchanged.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing bob, the blade-hood breathes (flare 0.36..0.48), tongue flicks, head turns, tail sways low; pistol in the right claw muzzle-up, left blade in reverse grip |
| sneak | move | 8 | 10 | yes | low stalking crawl-walk on the gait phase (ph = j/8, stride 0.8 m), bob, tail sway, tongue tasting, pistol carried muzzle-up |
| needle_shot | attack | 6 | 10 | no | the arm levels (hood flares, optic glows = wind-up), two suppressed needles with a small flash (bolt 0.6 / 2.2 / 0.6 m out), recover |
| blade_flurry | attack | 6 | 12 | no | pistol holstered at the hip, both blades drawn; wind-up: arms cocked across (hood fully flared, jaws wide); slash right, slash left (venom trails), cross-cut with an impact burst; recover |
| shadow_strike | signature | 8 | 12 | no | the cloak shimmers in a coiled crouch (wind-up); dashes in two shimmering bounds; twin-blade kill with an impact burst and grit; recover |
| grapple_exfil | move | 8 | 10 | no | the left arm swings out-forward (launcher glows = wind-up), fires, the hook flies, the line sets and pulls the Shade off the ground (air 0.15 -> 1.2 m) |
| evade | defense | 4 | 10 | no | shimmering sidestep hop, blade and pistol kept low |
| death | death | 6 | 8 | no | hit recoil (hood snaps wide), stagger, knees buckle, falls back; the arms flop out to the ground; runes fade |

Parts: predator body (digitigrade legs, banded tail, keel chest), viper head with fangs and forked tongue, the ARMOURED
BLADE-HOOD (shingled bronze-edged black lames, widened 1.12 x 1.06 at 1x by the shared viper lib), skull lames lying
flat (no horns), serpent-forged power armour in the war-guard finish, long ragged hunter camo stealth cloak with the
team band, grapple launcher on the left forearm (winch drum, loaded hook), MK3 suppressed needle pistol (right claw, or
holstered at the right hip), twin bone blades (left claw; right claw when the pistol is holstered, else sheathed across
the lower back). FX (FX pass only): suppressed flash + needle, venom swing arcs, impact burst, stealth-cloak shimmer
(glass speed streaks + glints), grit, grapple hook in flight, grapple line, anchored hook.

Cell 136 x 112 at 1x (272 x 224 @2x), pivot (68, 80). b9's 96 x 86 / (46, 60) clipped the needle (needle_shot frame 3,
facing 0, @2x) and the grapple hook / line (grapple_exfil frames 0, 3, 4, 5, 7) in the s12 verify run before the cell change.

## Sprite-stage changes (s12; M8) and why
Evidence: `/home/claude/vh18/v2/evidence/m8/viper_shade-sweep.json` (+ `-sweep.log`; every frame of every set and the 6
concept poses, 8 facings, FX on, HD off, DENS 1; tool `/home/claude/vh18/v2/scratch/s12_sweep.gd` = s11g_sweep.gd
(3D horn, ORCH seq 340 screen horn, seq 518 upright-near-head, strut) + Shade segments (needle pistol, both bone blades,
grapple hook in flight); thresholds unchanged), `-build.log`, `-guard.log`, `-verify.log`. Pre-fix baseline with the same
tool: `/home/claude/vh18/v2/scratch/s12_base/viper_shade-sweep.json`. Probes: `scratch/s12_v1.log`, `scratch/s12_v2.log`
(`s12_sweep.gd --var=`). Summary script `scratch/s12_an.py`.
- Baseline (50 set frames): 3D horn 0; screen horn 19 frames; upright-near-head geometry 30 frames (the kit tail standing
  beside the blade-hood in facing 1 (also 0 and 2) in idle 1, sneak 0-4, needle_shot, blade_flurry 0-4, shadow_strike 0-6,
  grapple_exfil 5-7, up to 1.85 m above the hood-top line; death 3-5: the arms, pistol and blade pointing at the sky after
  the back-fall); strut FAIL 41 frames (pistol in the claw pointing down-forward onto the shins / ground line in facings
  0-2; the holstered pistol's muzzle in the ground band in facings 5-7; the shadow_strike blades pointing forward-down
  below the ground line in facings 0-2).
- Now (full build, 50 set frames): 3D horn 0; upright-near-head geometry 0 frames (the 5 geometry entries are concept
  poses); strut FAIL 1 frame (grapple_exfil 3: the hook in flight, FX, facing 1, 0.47 m above the ground line); screen horn
  9 frames, all FX parts (below); yaw equivariance 0.0 m.
- Tail (every set but evade and death): carried low by pitch, `tail_el` -0.2 (VL.tail_carry, the s11g Tactician fix);
  probe s12_v1: clears the tail hit in idle 1, sneak 1, needle_shot 1, blade_flurry 1-2, shadow_strike 2, grapple_exfil 7.
  Same tail, same sway. ORCH default (builder).
- Pistol in the claw: new key `tilt` (as the s11 Tactician): muzzle lifted 0.7 (idle, sneak, shadow_strike 0-1, death 0-1;
  0.35 death 2), 0.5 (needle_shot 0 and 5), 0.1 while aiming (needle_shot 1-4; 0.2 put the pistol 0.06 m over the hood in
  facing 5, probe s12_v1). grapple_exfil: `cd` (0.3, 0.5, 0.8), `cdw` 3 (held out and up at the right; hanging it read as
  a strut in facings 0-1 and 7).
- Holster: new keys `hz` (lift) / `hx` (forward angle); every holstered frame uses `hz` 0.25 (hip instead of thigh).
- shadow_strike 2-7: the blades ride reverse grip (`fg` 0) nudged up (`bd` (0, 0, 0.3)). Forward grip pointed them at the
  ground in facings 0-2 (strut FAIL, up to 0.54 m below the ground line); raised forward (arms up) they stood upright over
  the hood in facings 4-6 (probe s12_v2 `d_arm`, rejected for the horn rule). Same blades, same claws.
- Shimmer: new key `shz` scales the streak heights (0.8 shadow_strike, 0.7 grapple_exfil): the streaks peeled back over
  the hood in facing 1 (FX screen horn, probe s12_v2).
- death: the arms flop out to the ground (end angles [-0.25, 0.9, 0.3], the Tactician / Heavy fix) instead of pointing up
  after the back-fall.

## s12c fix: r8g REJECT F1 (grapple_exfil antenna read, board seq 571)
Evidence: `/home/claude/vh18/v2/evidence/m8/viper_shade-sweep.json` / `-sweep.log` now come from
`/home/claude/vh18/v2/scratch/s12c_sweep.gd` (s12_sweep.gd, every threshold unchanged, plus: segments `l_upper_arm`,
`launcher` (elbow -> launcher mouth) and `grapple_line` (mouth -> anchor); `grap`: per facing, the screen angle from
vertical of those segments and of the flying hook, and their height above an ARMS-DOWN hood top; `upright_geo_ad`: the
s11g upright check against that arms-down hood top. Sweep gap found by r8g: the posed body's raised arm raised its own
hood-top line, so the launcher spike was never seen). Probes `scratch/s12c_v0..v6.log` (v0 = before the fix).
- Before (v0, facing 5/6): forearm + launcher 0.17-0.57 m above the arms-down hood top (frames 1-7); flying hook 0.8 deg
  and line 7.0-9.2 deg from screen-vertical (facing 5).
- Change (sprite sets only; `poses()` and the concept sheet unchanged): `la` [1.25, -0.3, 0.8] (arm held lower, forearm
  level and forward-right of the snout; was [1.95, 0.35, 0.1], forearm 20 deg up and 21 deg left); anchor (4.0, 0.22,
  2.5) (was (3.4, -1.2, 3.6)): plan direction ~12 deg right of forward, the middle of the widest gap between facing rows
  (rows are 45 deg apart plus V7.HEAD_TWIST 0.36 rad on rows 1 and 5, so a -22.5 deg direction would sit 1.9 deg off the
  view axis in rows 1/5), line climb 11-22 deg; frame 2: no line sag (`hsag` 0); frame 3: hook 2.4 m (was 3.0); hook
  claw ring phase 0 (`hph`, new ADD-ONLY lib function `VL.grapple_hook_ph`). Same launcher, line, hook, claws.
- After (final sweep, grapple_exfil frames 0-7, all 8 facings): launcher/forearm >= 35.0 deg (it is never above the hood),
  flying hook >= 35.0 deg, line >= 38.0 deg from screen-vertical; launcher and upper arm 0.35-0.79 m BELOW the arms-down
  hood top in every facing; upright geometry 0; strut FAIL 0 (the old frame-3 hook FAIL is gone).
- @2x crop read: `/home/claude/vh18/v2/scratch/s12c_grapple_exfil_2x_r0-7_f0-7.png` and the zoom
  `s12c_grapple_exfil_2x_r456_f12467_x1.5.png`.

ORCH defaults (builder): all the s12 and s12c changes above; the cell; fps values and set timing from b9; the hood flare is 0.9-1.0
in the wind-up and attack frames.

## Known weaknesses
- FX screen horn (ORCH ledger seq 365: the reviewer decides by crop): needle_shot 2-4, facing 5: the needle and flash
  (parts 20-21) 0.82-1.83 m above the hood-top line, 2.3-3.9 m from the head; at @2x it shows as a short thin green tick
  above the hood (s12 read of `scratch/s12_comp_risk.png`, needle_shot frame 3, facing 5; r8g ruled it not a horn).
- grapple_exfil (after s12c): seen from behind, the line still rises above the hood: facing 5 frames 3-7 it leaves the
  hood's top-right edge and runs up-right at 36-52 deg from vertical (a diagonal, not a pole); facing 4 up-left at 35-51
  deg; frame 2 the small hook shows as an orange speck just over the hood top in facing 5 (screen horn +0.28 m, FX).
  The hook's claw spikes (0.1-0.2 m pieces at the line end, 0.6-1.5 m above the hood top, facing 5) still count as FX
  upright pieces at 17.8-29.5 deg (UPX, parts 21/22): with three claws 120 deg apart one projects near vertical from
  some side; claw phase 0 was the best of the probes (s12c_v5/v6). Reviewer call (ledger seq 365).
- Sweep scope: the new `launcher` (forearm) segment also enters the strut check and shows 9 set frames with the left
  forearm tip 0.21-0.48 m above the ground line in facings 1-2: blade_flurry 1, 2, 5 and shadow_strike 0-5 (sets not
  touched by s12c; not changed; the s12 segments alone give strut FAIL 0). `grap` also lists death 4-5 (falling / lying
  body: the arms-down hood top is not defined there; death 5 has no hood-top points, sentinel value).
- shadow_strike 2-7 use reverse grip, while the approved panel shows a forward-grip X kill (reason above).
- Strut warnings (tip below the knee line, above the 0.5 m ground band): `strut_warn_entries` in the sweep JSON, concept
  poses included. The concept poses in `poses()` are unchanged, so the sweep still reports them (pose:grapple_exfil tail
  and pistol).

Files: `tools/art/g18_vh2_viper_shade.gd` (model by b9; s12: CELL/PIV, keys `tail_el`, `tilt`, `hz`, `hx`, `shz`, `r.pidx`
part map, sets() fixes), `tools/art/g18_vh2_viper_lib.gd` (unchanged by s12; s12c ADDED `grapple_hook_ph` only; s12c also added
unit keys `hsag`, `hph`, `hopen`), `docs/g19/vhessar_v2/viper_shade/` (sheets
1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).
