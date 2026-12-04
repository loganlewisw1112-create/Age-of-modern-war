# MOTION12, lane `m_fit`: vehicles of `g12_fit`, `g12_anim` and the two APCs of `g12_cnb`

Contract: `docs/g12/MOTION12_CONTRACT.md`. Code: `tools/art/g12_anim.gd` (section MOTION12 after `anim12`, plus the
changed parts of `anim12`, `_a12_params`, `_a12_draw`, `_a12_geo`), hooks in `tools/art/g12_fit.gd` (`AN.spin_put`)
and `tools/art/g12_cnb.gd` (APCs: `AN.anim12` after `G7Anim.apply`, `_hd_motion`). The foot soldiers and crews of
these groups were not touched (see "Unchanged files").

## Results

See "Check lines" at the end (filled from the last fresh regenerate of all three groups).

## What a picture allows, and what it does not

Every unit here except the two APCs is an owner-approved older picture with no model behind it. Nothing can be
re-rendered in a new pose. The approved `idle` cell of each facing is split into parts (shadow / rotor disc,
running gear, hull, weapon capsule, four legs) and the parts are moved and redrawn. The old columns and the idle
frame are unchanged (the ANIM12 check compares them with the baseline). The APCs are model-built, but the model
belongs to `tools/art/g7_cn_vehicles.gd` (not this lane), and it has no wheel-turn or suspension pose, so the APC
motion frames come from the same part animator laid over the rendered model's idle cell.

### Kinds (`anim61.motion12.kinds`)

| Picture kind (`anim12.kind`) | motion12.kinds |
|---|---|
| track | `tracked` |
| wheel | `wheeled` |
| walker4 (Colossus, exo mule) | `walker` |
| heli, tilt, quad, prop, fan | `spin` |
| jet (x_patron_cas) | `jet` |
| hover (maintenance drone) | `hover` |
| boat (patrol boat, river ghost, smuggler boat, mini sub) | `static` |

Boats: the contract's list has no water kind. They are marked `static` (no running gear, no visible propeller:
the screws are under water in the pictures). Their hull pitch, heave, bow wave and wake from ANIM12 stay.

### Wheels (`roll`)

- `move12` has 8 frames. The dark tyres of the picture are found in the lower half of the silhouette (dark blobs,
  team colour excluded), split along the travel direction into wheels as tall as the blob, and made part of the
  running gear (they stay on the road while the hull bounces 0 / -1 px and pitches a little over them).
- Each wheel face is redrawn as an ellipse in the wheel plane (forward radius from the game's ground projection,
  up radius from the blob): five tyre lugs (light face, dark gap), a steel hub, five hub bolts, a darker cap.
  It turns 27 degrees a frame, top going forward. 8 x 27 = 216 = 3 x 72, so the five-fold wheel closes its cycle;
  27 is 3/8 of the 72-degree repeat, so it reads as forward rolling, not a backward strobe.
- `wheel_r_m` is the median tyre up-radius of the picture divided by 9.8 px/m (art scale), snapped to 0.05 m and
  kept in 0.3 to 0.8 m. `move12_tile = 4 / (8 x r x 27 deg in rad)`, so the wheel turns exactly by the distance.
- Facings where the vehicle drives straight at the viewer (8-facing sheets, rows 1 and 5) show the tread edge-on:
  lug bars run down the tread instead.
- Limits: the tyres are 2 to 4 px tall at game size, so a lug or bolt is one pixel; where a tyre is hidden by the
  hull or lighter than the threshold it is not found and keeps its picture (it still stays planted only if it lies
  in the gear band).

### Tracks (`track`)

- `move12` has 8 frames. Over the dark running gear, tread bars of a drawn link pitch of 0.5 m run by the distance
  travelled, 3/8 of a link a frame (3 links per cycle, `move12_tile = 4 / 1.5`). The bottom run goes back and the
  top run forward (in the body frame), as on a real track. Only dark pixels (track) take the bars, so a pale glacis
  that dips into the gear band is left alone.
- A real MBT link is about 0.15 to 0.2 m: about 1.5 px here, too fine to show moving. One drawn bar stands for about
  three links. The road wheels and sprocket are not separable in these pictures; they keep their picture.
- The hull rides the suspension: bounce 0 / -1 px over the cycle and a small pitch.

### Walkers (`gait`)

- Colossus (m_colossus) and exo mule (x_exo_mule). 8 `move12` frames, one lateral-sequence walk (Hildebrand's
  footfall order hind, fore, hind, fore on alternating sides; swing starts at 0, .25, .5, .75), duty factor 0.75,
  so exactly one foot is in the air at a time and three carry the machine.
- `_m12_foot` is the one gait function: stance moves the foot back at exactly body speed (0.75 stride over 0.75 of
  the cycle, so no slide), swing lifts it (sine) and carries it forward to plant. The same function writes
  `motion12.gait.feet_x / feet_z` and poses the legs. Feet move on the game's ground projection (a 4 m tile is
  64 x 32 px), so they keep pace with the ground in the game. Stride: Colossus 1.6 m (`move12_tile` 2.5, lift 0.4 m),
  exo mule 0.8 m (`move12_tile` 5, lift 0.2 m): the heavy machine slow and long, the small one quick and short.
- Body: sinks a pixel as each foot takes weight, rises at mid-stance, rolls a pixel toward the side carrying it,
  pitches a little as a fore foot plants.
- Turning on the spot: `turnstep12_l` / `turnstep12_r`, 4 frames each: one foot at a time (lateral order) lifts and
  steps round, the planted feet are carried the other way as the body turns over them, fore and hind opposite.
- What a picture cannot give: the legs are found as the lowest part of the silhouette split in four by fore/aft and
  side. Each leg is posed by pivoting at the hip and moving its foot (a shear down the leg): **not a two-bone solve
  with fixed segment lengths, no knee or hock bend, and the foot is not kept flat**. On the facings where the near and
  far legs overlap, the split can put pixels of one leg with the other. The exo mule's legs are short stubs under
  the hull, so its walk is a few pixels. The `gait` entry carries `"pose"` saying this. Arms and antennas do not lag
  (the gun lag was tried and dropped: the weapon capsule is only the muzzle end of the barrel, so lag tore it).

### Spinning parts (`spin12`)

- `units/<id>_spin.png` and `_spin@2x.png` (Scale2x enlargement, `hd_upscaled: true`), same cell, pivot and facing
  rows as the unit sheet (four rows for the four-facing sheets), 6 phases over one blade interval.
- Each phase: a faint disc (alpha 0.14) and per blade a motion-blurred streak (lead edge dark, four trailing
  copies fading over up to 0.7 rad, a light tip mark), in the rotor plane (an ellipse half as tall as wide).
- Hubs, per facing, as found by ANIM12: helicopter, the centre of the translucent rotor disc (over the middle of the
  span where the blades are drawn opaque: x_silent_rotor); tilt-rotor, the two wingtip nacelles; quad, the four arm
  tips; ducted fans, the orange duct rims; prop drones, the pusher at the tail.
- `hz` (phases a second): rotor 24 idle / 30 move, prop 20 / 26, fan 12 / 16; `ramp_s` 0.8 rotor, 0.4 others;
  `skip` empty (these units are always airborne in the game).
- The ANIM12 body frames no longer draw blades (they used to draw four blade phases); the layer does that now.
- Limits: the approved pictures already contain their still rotor (a disc or opaque blades). That stays (the body
  sheet does not change), so the streaks turn over a still picture of the rotor; on x_silent_rotor that picture
  is many opaque blades, which reads busier. No body occlusion is cut out of the layer (rotors sit on top here).

### Recoil (`fire12`, `kick12`)

- 4 frames: shot (weapon capsule at full travel, flash), mount at its furthest (hull rocked back a pixel), return
  with a small overshoot, settled (only a thin wisp of smoke). Light weapons (MG, autocannon, rockets,
  recoilless, beam) make the mount shudder on the shot frame instead.
- Weapon travel in px (about 9 px/m): tank gun 4, 2, 0, 0 (a 120 mm gun recoils about 0.48 m: CN120-25 and the
  compact 120 mm gun brochure), autocannon 2, 0, 2, 0 (x_refit_ifv, now weapon `ac`), MG 1, 0, 1, 0, mortar and
  rail 2, 1, 0, 0, rockets / recoilless / beam none (no recoil on the launcher).
- `kick12` (m): gun 0.25 (a_ugv 0.12), autocannon 0.08, MG 0.03, rockets 0.06, mortar 0.12, recoilless 0.04,
  beam 0.02, rail 0.3, APC hull 0.05.
- APCs: their guns are the shared `_gun` / `_rkt` overlay sheets, so the main sheet's fire12 is the hull taking the
  shot (back, back and down on the suspension, overshoot, settled). The overlay sheets were not changed.

## Per unit

| Unit | Group | kinds | move12 | Other data | Weapon / kick12 | Not possible from the picture |
|---|---|---|---|---|---|---|
| a_laser_tank | g12_fit | tracked | 8 | track 0.5 m x 3 | beam / 0.02 | road wheels, sprocket |
| a_mlrs | g12_fit | tracked | 8 | track | rocket / 0.06 | road wheels |
| a_ugv | g12_fit | tracked | 8 | track | gun / 0.12 | road wheels |
| g71_hunter_tank | g12_fit | tracked | 8 | track | mg / 0.03 | road wheels |
| g71_ugv_mg | g12_fit | tracked | 8 | track | mg / 0.03 | road wheels |
| g8_b_cargo_carrier | g12_fit | tracked | 8 | track | unarmed | road wheels |
| g71_robot_mule | g12_fit | wheeled | 8 | roll | unarmed | six wheels (not a walker: the picture is a 6x6) |
| m_colossus | g12_fit | walker | 8 | gait, turnstep | rail / 0.3 | two-bone legs, knee bend, flat foot |
| a_g71_conductor | g12_fit | spin | 4 | spin12 rotor | rail / 0.3 | |
| a_transport_gunship | g12_fit | spin | 4 | spin12 rotor | mg / 0.03 | |
| g7_a_strike_drone | g12_fit | spin | 4 | spin12 rotor (quad) | unarmed | |
| cn_vanta_b | g12_fit | spin | 4 | spin12 fan | mg / 0.03 | |
| a_g71_maint_drone | g12_anim | hover | 4 | | unarmed | |
| x_captured_tank | g12_anim | tracked | 8 | track | gun / 0.25 | road wheels |
| x_refit_ifv | g12_anim | tracked | 8 | track | ac / 0.08 | road wheels |
| x_exo_mule | g12_anim | walker | 8 | gait, turnstep | mg / 0.03 | legs are stubs: walk is a few px; no knee bend |
| x_ghost_drone_carrier, x_ghost_runner, x_shock_truck, x_stealth_apc, x_technical_mg, x_technical_aa, x_recovery_truck | g12_anim | wheeled | 8 | roll | mg / 0.03 | wheels hidden by the hull stay as drawn |
| x_technical_mortar | g12_anim | wheeled | 8 | roll | mortar / 0.12 | |
| x_technical_recoilless | g12_anim | wheeled | 8 | roll | recoilless / 0.04 | |
| x_technical_rocket | g12_anim | wheeled | 8 | roll | rocket / 0.06 | |
| x_mini_sub, x_patrol_boat, x_river_ghost, x_smuggler_boat | g12_anim | static | 4 | | rocket / mg | no visible screw; no water kind in the contract |
| x_patron_cas | g12_anim | jet | 4 | | rocket / 0.06 | |
| x_recon_drone, x_stealth_drone | g12_anim | spin | 4 | spin12 prop | mg / 0.03 | |
| x_shock_drone | g12_anim | spin | 4 | spin12 rotor (quad) | mg / 0.03 | |
| x_silent_rotor | g12_anim | spin | 4 | spin12 rotor | mg / 0.03 | still opaque blades stay under the streaks |
| x_stealth_transport | g12_anim | spin | 4 | spin12 rotor (tilt) | mg / 0.03 | |
| g7_b_cn_strike_apc, g7_b_op_tactical_apc | g12_cnb | wheeled | 8 | roll | hull / 0.05 | wheel turn and suspension are not in the model (g7_cn_vehicles.gd, not this lane): drawn over the rendered idle; their @2x motion columns are Scale2x |

## Unchanged files

Every file of the three groups was hashed before the first edit (`.plan/s12/tmp/m_fit/before.md5`). See the end of
this file for the comparison of the soldier and crew files.

## References (web, this lane)

- Quadruped walking: lateral-sequence footfall order, duty factor above 0.5 for a walk, typical walk duty about 0.65
  and hind-fore phase about 25 % (Wikipedia "Gait"; PMC review of quadruped gaits; RVC repository papers on
  primate walking).
- Tank gun recoil stroke: CN120-25 485 mm; compact 120 mm gun brochure mean 480 mm, max 500 mm; a JANNAF/NDIA
  tutorial assumes 0.5 m.
- Not searched (budget): rotor blur and wheel references; the blur and lug drawing follows general knowledge.

## Check lines (fresh regenerate of all three groups, 2026-12-03, run in parallel; then these checks)

```
MOTION12_CHECK group=g12_fit units=12 ok=12 fail=0 walker=1 wheeled=1 tracked=6 spin=4 armed=9
MOTION12_CHECK group=g12_anim units=24 ok=24 fail=0 walker=1 wheeled=10 tracked=2 spin=5 armed=23
MOTION12_CHECK group=g12_cnb units=2 ok=2 fail=0 walker=0 wheeled=2 tracked=0 spin=0 armed=2
ANIM12_CHECK group=g12_fit units=12 ok=12 skip=0 unarmed=3 fail=0
ANIM12_CHECK_INF group=g12_fit units=19 ok=19 skip=0 fail=0
HD12_CHECK group=g12_fit units=31 ok=31 skip=0 upscaled=31 fail=0
ANIM12_CHECK group=g12_anim units=24 ok=24 skip=0 unarmed=1 fail=0
HD12_CHECK group=g12_anim units=24 ok=24 skip=0 upscaled=24 fail=0
ANIM12_CHECK_INF group=g12_cnb units=18 ok=18 skip=0 fail=0
HD12_CHECK group=g12_cnb units=20 ok=20 skip=0 upscaled=0 fail=0
```

The g12_cnb HD line counts `upscaled=0` because the APC entries keep their model-drawn `hd` block; their MOTION12
columns (from `hd.upscaled_from_col` on) are Scale2x enlargements, which the check does not see as upscaled.

Strips (`.plan/s12/strips/m_fit/`, `<id>_motion.png`, `<id>_spin.png`) looked at: x_technical_mg, x_captured_tank,
x_silent_rotor, m_colossus, g7_b_op_tactical_apc, a_transport_gunship, cn_vanta_b, x_stealth_transport, plus
zoomed crops. Seen there: the truck tyres turn but are 2 to 4 px (the lug and bolt pattern reads as flicker more
than as a wheel at 1x); the APC's eight wheels read well; the tank's tread bars run; the gunship's rotor blur
reads well; the Colossus feet visibly step but its long straight legs only lean (no knee). Weak: the Vanta's ducted
fans are small on several facings, and the tilt-rotor's (x_stealth_transport) discs sit inboard of the wingtip
nacelles, because its wingtips are cut off at the cell edge in the old picture and the hubs are placed from the
lateral extremes of what is left. Not looked at one by one: the other 26 units (they pass the checks).

## Hashes

Before the first edit all 1420 files under the three groups and tools/art were hashed
(`.plan/s12/tmp/m_fit/before.md5`; after: `after.md5`). Soldier and crew files (every `units/<id>*` of an
`infantry` entry of the three groups): 166 of 166 byte-identical. Of all asset files: 869 unchanged, 149 changed
(vehicle sheets, masks, @2x sheets and the three manifests), 18 added (9 spin layers and their @2x), none removed.
No building or icon file changed.
