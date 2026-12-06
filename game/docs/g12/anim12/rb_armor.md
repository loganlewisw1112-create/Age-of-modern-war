# REBUILD12 lane rb_armor: seven ground vehicles rebuilt as models

Model file: `tools/art/g12_rb_armor_models.gd` (metres, x forward, y right, z up). Contract:
`docs/g12/REBUILD12_CONTRACT.md`; pipeline keys: board `fact rb.api`; eight rows for every unit: `fact rb.rows8`.

## Shared mechanisms (all seven)

- **Tracks** (`_track`): the belt is a closed loop round the road wheels, the sprocket and the idler and over the
  return rollers. Grouser bars, pins and guide horns sit at a fixed link pitch (`pitch_m`) and run round the loop by
  `D`: back along the ground run and forward along the top run, as a real track does under a moving hull.
- **Road wheels** (`_roadwheel`): dual rubber-tyred wheels with a dished disc, three lightening holes, a six-bolt hub
  and swing arms. They turn by `-D / r` and ride up and down on their own suspension travel (`bump`). The drive
  sprocket (`_sprocket`) has twelve teeth turning with it. Return rollers turn too.
- **Wheels** (`_tyre`, robot mule): off-road tyres with 15 chevron lugs, rim, six hub bolts and three spokes, turned by
  `D / r`. They have 3-fold symmetry (`wheel_sym` 3) and trailing-arm travel. The mule skid-steers: in a turn the two
  sides turn at different rates.
- **Weapons**: barrels recoil along their axis (`rec`, travel in `rec_m`). Each model draws its own flash and smoke
  (`own_fx`) at the recoiled muzzle; `muzzle` is the rest muzzle. Hull pitch, lift and roll are left to the pipeline
  (rb.api).
- **Reload** (`ld`): each armed unit shows the reload. Laser tank: the fin-stack cover raised, with a coolant can.
  Hunter tank: the feed cover up and a fresh belt box rising. MLRS: the boom up and a pod coming in. Captured tank: a
  125 mm round going down the gunner's hatch. Refit IFV: a belt box handed in through the hatch.
- **Idle** (`idle12`): turrets (laser, captured, refit) and the MLRS launcher traverse a little with `scan`; aerials
  sway; exhaust puffs; the cargo carrier's loose tarp corner moves in the wind. Each idle frame differs from the one
  before it on every facing (ANIM12 needs 3 px).
- **Reload runs one way** (rb_armor2): the reload frames are no longer symmetric in `ld` (a sine made the first and
  last reload frames identical, 0 px apart). The hunter's fresh belt box, the IFV's belt box and the MLRS boom now
  move steadily through the reload; the captured tank's gun goes to its loading elevation (`elev`) and back.
- **Hi-def** (`hk` 2, `_hd(a)`): only the @2x sheet gets the extra detail, so it is more than a bigger copy. MBT hull
  (laser, hunter): tow cables with thimble eyes sagging along the skirts, shovel and crowbar on the deck, the glacis
  weld seam, spare track links, mud flaps. Laser: turret weld seams, lifting eyes, fin-stack bolt rows, emitter clamp
  bands, the dome seam. Hunter: turret seams, missile-box straps and bolts, sight wiper, hull magazine lid. MLRS: pod
  rivet rows and lifting lugs, cab door hinges and mirrors, the boom cable, tie-down rings. Cargo carrier: tarp folds
  and grommets, stake bolts, jerrycans, wiper, cab seams. Mule: ratchet straps, crate stencil, lidar ring, access
  panels, grab handles. Captured tank: ERA bolts, skirt flap seams, the snorkel tube, tow cables, spare links on the
  glacis. Refit IFV: driver's periscopes, hull weld seams, tow cable, spare links on the bow, turret ring bolts.
- **Damage** (`damaged`): scorch marks, shot holes with torn bright rims, smoke and fire from the engine deck.
- **Bay** (`bay`): hatches, tail rail and rear doors open.

## a_laser_tank: Laser Tank (Human A, heavy, g6_tank_laser)

- **References.** The US Army MEHEL / HEL MD vehicle lasers: a turreted beam director with a large aperture and a
  heat-rejection stack (army.mil article 184353; the HEL MD-TC fact sheet in the UNT web archive). Running gear from
  the T-72 / MBT class: six road wheels, a rear sprocket and three return rollers (FAS T-72 page).
- **What differs from the old picture.**
  - The flat sprite is now a tank hull with a sloped glacis, skirts over the upper half of the road wheels, an engine
    deck with grilles, lights, tow eyes and stowage.
  - (rb_armor3) The turret is a low laser weapon station carrying an elevating mast (collar, two telescoping
    sections, the power and coolant cables clamped up its side) and a beam-director head on a yoke: the head trains
    on the mast top (`scan`) and elevates in the yoke, with a telescope barrel, sun shade, aperture window, a tracking
    camera and an electronics counterweight. This restores the tall mast of the old picture. A short dazzler /
    range-finder pod on the mantlet stands in for the old thin forward tube.
  - The power and cooling pack (fin stack, grey as in the old picture) has two fans turning in their guards, side
    louvres, capacitor status lights (amber at rest, cyan when charged) and cable runs to the turret ring.
  - Fire: `fire12_3` (the frame before the shot in the loop) is the charge-up: aperture ring lit, sparks in the
    window, status lights cyan. `fire12_0` / old `fire`: a cyan beam with a white core leaves the aperture along the
    director's line, with a bloom at the aperture; its length is clipped per row from the projected direction, so it
    stays inside the cell (up to 33 px across, 20 px down, 3 px up). `fire12_1`: a thinner pulse that has left the
    aperture. The fins glow and a heat shimmer rises off the radiator while and after it fires. No barrel recoil: a
    laser has none; the head jitters slightly in train while lasing.
  - The team colour is on the turret sides, where the old stripe was.
  - Added reference (rb_armor3): Rheinmetall Skyranger 30 HEL, a laser weapon station in a turret on a tracked or
    wheeled chassis with the laser source and cooling in the hull (https://newatlas.com/military/skyranger-30-hel-air-defense-cannon-missiles-laser-weapon).
- **Scale.** 0.82 of a 6.75 m hull. True scale is 95 px long and 63 px tall in a 96 x 60 cell.

## g71_hunter_tank: Hunter Tank (Human A, unmanned heavy, g71_mg_belt)

- **References.** Uran-9 (army-technology; Wikipedia): an unmanned tracked combat vehicle with a remote turret and
  missile launchers on the turret sides.
- **What differs from the old picture.**
  - The same hull as the laser tank (the old picture shared that base) has no crew hatches.
  - A low remote turret carries a belt-fed heavy machine gun, with an ammunition box and a belt that steps on with
    each burst and throws cases.
  - It keeps the missile box on the right turret side, the panoramic sight on its mast and the red sensor eyes.
  - As in the old picture, it has no team-colour mask.
- **Scale.** 0.82, larger than a Uran-9 (5.1 m) to fit its heavy role and the old size.

## a_mlrs: MLRS (Human A, rocket artillery, 12 rockets)

- **References.** M270 MLRS (Wikipedia; British Army GMLRS page; Army Recognition): 6.85 x 2.97 x 2.59 m, an
  armoured cab forward on a Bradley-derived chassis (front sprocket), and a launcher-loader module with two six-round
  pods.
- **What differs from the old picture.**
  - The armoured cab has louvred windows, roof hatches, the beacon and an aerial.
  - On the turntable, the launcher box carries team-coloured pod sides, as in the old mask, and twelve tube caps.
  - The reload boom is folded along the top.
  - Fire: the box is laid up 0.35 rad about its rear trunnion, a rocket leaves with its motor flame and there is
    backblast smoke; over the second half of the fire cycle the box comes back down to travel, so the last fire
    frame settles (MOTION12).
  - Reload: the boom rises and a fresh pod comes up.
- **Scale.** 0.8 of the M270 (scale_note). At true scale the box and cab filled the 84 x 64 cell, cut its top and
  right edges and stood 1.66 times the old picture on the head-on rows.

## g8_b_cargo_carrier: Tracked Cargo Carrier (Human B, logistics)

- **References.** M548 (AFV Database; FAS): M113 running gear, a cab forward, and an open bed with canopy bows and a
  tarp.
- **What differs from the old picture.**
  - The cab has a windscreen, doors with windows and a roof hatch, and the exhaust stack has a rain cap.
  - The orange-red stake sides and rails surround a tarped load roped down over the bows.
  - The tarp corner flaps when the carrier moves. Four road wheels a side, with a front sprocket.
  - The team patch is on the cab door, where the old 3 px mark was.
  - It is unarmed, so its fire and recoil frames show an exhaust puff.
- **Scale.** The old entry's 3.4 m (scale_note): a true M548 would be 1.7 times the old picture.

## g71_robot_mule: Robot Mule (Human A, unmanned support runner)

- **References.** HDT Hunter WOLF 6x6 (HDT product page; HDT data sheet rev 14: 2.5 x 1.4 x 1.0 m).
- **What differs from the old picture.**
  - The old ambulance-based box becomes a low 6x6 robot with independent trailing arms.
  - The deck carries a tube cargo frame with a crate, ammunition cans and a white casualty-litter case with a red
    cross, which keeps the old mark.
  - It has hazard-striped bumpers and a sensor head with a lidar puck and stereo cameras that looks round with
    `scan`.
  - The tall whip aerial flexes with sway and with movement.
  - Unload: the tail rail drops and the crate slides back.
- **Scale.** 1.35 of a WOLF: at true size it would be under 0.6 of the old picture.

## x_captured_tank: Captured Tank (Shadow Coalition, heavy, tank_cannon)

- **References.** T-72 (FAS; Wikipedia): six large road wheels, a rear sprocket, three return rollers, a 125 mm gun
  and rear fuel drums; the B model carries Kontakt-1 ERA.
- **What differs from the old picture.**
  - The plain wedge becomes a T-72B: the sand hull of the old picture with the cast dome turret repainted grey.
  - It carries Kontakt ERA bricks on the turret and glacis, rear drums, an unditching log and sandbags.
  - Fender boxes are mismatched (one olive), a welded slat cage covers the turret bustle and there is a pennant.
  - Fire: the gun recoils 0.3 m (model metres), with a short forward fireball and side blast, smoke and dust thrown up
    ahead. The fireball is kept short so it stays in the cell.
  - Reload: the gun goes up to the autoloader's loading elevation and back while a round goes down the gunner's
    hatch.
  - Unload: the hatches open.
- **Scale.** 0.6 of a T-72: true scale is about 106 px across a diagonal row in an 80 px cell. The model is drawn
  0.3 m behind its origin, so the hull rear and the gun tip sit evenly in the cell on the side rows (at 0.66 and
  centred on the hull the gun was cut at the cell edge on rows 3 and 7).
- **Rows.** Eight rows now (owner, rb.rows8).

## x_refit_ifv: Refit IFV (Shadow Coalition, light, autocannon)

- **References.** BMP-2 (Tanks Encyclopedia; Wikipedia): a ribbed wedge bow, six road wheels, a front sprocket, rear
  door-tanks and the 30 mm 2A42 in a two-man turret.
- **What differs from the old picture.**
  - It keeps the dark grey wedge and the cyan sensor of the old picture.
  - It now has a ribbed bow, firing ports and roof hatches, smoke dischargers and the long thin 30 mm gun with its
    recoil jacket.
  - A sensor pod replaces the ATGM, and lighter replacement plates are bolted on.
  - Unload: the rear doors and roof hatches open.
- **Scale.** 0.74 of a BMP-2, drawn 0.1 m behind its origin, so the gun and its flash stay inside the 80 px cell on
  the side rows (at 0.85 the gun touched the left edge on row 3 at idle).

## Checks (rb_armor2, scratch build `.plan/s12/tmp/rb_armor2/rb`)

Build: `g12_rb_run.gd` for all seven (runs 1 to 7 in `.plan/s12/tmp/rb_armor2/run*.log`); the latest build of every
unit prints no `RB_EDGE` line, so no opaque pixel of any frame on any row touches the cell edge.

```
RB a_laser_tank ... off=(3.0, 3.0) size 0.70..1.38 of the old picture
RB g71_hunter_tank ... off=(3.0, 3.0) size 0.79..1.38 of the old picture
RB a_mlrs ... off=(3.0, 2.0) size 0.64..1.32 of the old picture
RB g8_b_cargo_carrier ... off=(-1.0, 2.0) size 0.83..1.13 of the old picture
RB g71_robot_mule ... off=(3.0, 4.0) size 0.56..1.26 of the old picture (scale_note)
RB x_captured_tank ... off=(1.0, -6.0) size 0.56..1.07 of the old picture (scale_note)
RB x_refit_ifv ... off=(-1.0, -7.0) size 0.61..1.17 of the old picture
ANIM12_CHECK group=g12_fit units=5 ok=5 skip=0 unarmed=2 fail=0
HD12_CHECK group=g12_fit units=5 ok=5 skip=0 upscaled=0 fail=0
MOTION12_CHECK group=g12_fit units=5 ok=5 fail=0 walker=0 wheeled=1 tracked=4 spin=0 armed=3
ANIM12_CHECK group=g12_anim units=2 ok=2 skip=0 unarmed=0 fail=0
HD12_CHECK group=g12_anim units=2 ok=2 skip=0 upscaled=0 fail=0
MOTION12_CHECK group=g12_anim units=2 ok=2 fail=0 walker=0 wheeled=0 tracked=2 spin=0 armed=2
```

What the first scratch build failed, and the fix: laser and hunter bottom edge (placement raised 4 px); MLRS 1.66
times the old size, cut top and right, fire not settled (scale 0.8, box lowered over the fire cycle, shorter boom,
smaller rocket plume and backblast); mule bottom edge (placement, shorter whip); cargo carrier aerial at the top edge
(shorter aerial, placement); captured tank and IFV cut on the side rows by the gun (smaller scale, model drawn behind
its origin, shorter forward flash); the laser's coolant cover and damage smoke cut on row 1 (lower cover, lower
smoke); placement: the captured tank's and IFV's ground lines kept within 9 px of the old on every row.

## Still weak / not verified

- **Size on the diagonal rows.** The old captured tank and refit IFV are big flat wedges that fill the diagonal rows;
  the T-72 and BMP-2, with their long guns, must fit the side rows of the same 80 px cell, so on the diagonal rows they
  stand smaller than the old pictures (captured tank down to 0.56, inside the check only by its scale_note). The cell
  size belongs to the pipeline; a larger cell for these two would let them grow.
- The captured tank and IFV pivots sit 0.3 m / 0.1 m (model) ahead of the hull centre, to centre hull and gun in the
  cell.
- The look check was made on downscaled strips: role, palette, team-colour place and size were compared; frame to
  frame wheel and link motion and hull pitch were verified by MOTION12, not by eye at full size.

- The roster's three-quarter rows 1 and 5 are drawn at the V7 head twist; the old pictures show those rows head-on.
- Damage is subtle at 1x: the smoke column and holes are small.
- Road wheels, sprockets and idlers have different radii, so not every wheel closes its cycle exactly with the link
  pitch.
- Web research: six searches, no page fetches. The T-72 and BMP-2 layouts are confirmed only from the search
  summaries.

## rb_armor3 (polish lane, scratch build `.plan/s12/tmp/rb_armor3/rb`)

What changed:
- **Laser tank**: mast, trainable / elevating beam director, fans, cables, charge-up, beam, heat shimmer (above).
  Muzzle point moved to the director aperture (0.38, 0, 2.92).
- **Captured tank**: 0.6 to 0.63 scale; turret trained 0.32 rad right and the gun at 0.3 rad elevation (the old
  picture's gun is raised), fuel drums moved from behind the hull onto the rear deck, log moved forward; drawn
  0.25 m behind its origin. Muzzle (3.09, 1.148, 2.025). Gun recoil travel 0.5 m model (rec_m 0.34) with the bright
  tube showing behind the mantlet; kick_pitch 0.025. Reload: the gun drops from 0.3 rad to the loading angle and back.
- **Refit IFV**: 0.74 to 0.75 scale, centred on its origin, turret trained 0.35 rad right, 30 mm at 0.12 rad.
  Muzzle (2.849, 0.972, 1.699). Recoil travel 0.22 m model (rec_m 0.176), kick_pitch 0.025.
- **Hunter tank**: MG recoil travel 0.25 m model (rec_m 0.205), kick_pitch 0.02.
- **All seven, damage** (`_dmg`): wider scorch (about 1.2 times), holes 0.42 of the scorch, torn bright rims and
  splash scars, the first spot has a plate torn loose and bent out with a bright edge, four puffs of dark oily
  smoke and a two-colour fire.

Final size (RB line, min..max of the old picture over the eight rows): laser 0.91..1.38, hunter 0.79..1.38, MLRS
0.64..1.32, cargo carrier 0.83..1.13, mule 0.56..1.26 (scale_note), captured tank 0.65..1.18 (was 0.56), refit IFV
0.64..1.20 (was 0.61).

Why the captured tank and IFV stop short of 0.75: their weak rows are 1 and 5 (near head-on), where the old flat
wedge is seen across its diagonal. Training the turret widens those rows, but three limits meet: the gun and its
flash on rows 2, 3, 6 and 7 reach the side edges; the hull's near corner on rows 4 to 6 reaches the bottom edge (the
recoil body pitch pushes it further); and raising the picture to clear the bottom moves the ground line on the side
rows more than the check's 9 px. Builds at 0.68 / 0.8 reached 0.74 / 0.68 but cut the edge or failed the ground-line
rule (run1 to run3 logs). A larger cell for these two would let them reach 0.75.

Checks (after run6):
```
RB a_laser_tank ... off=(3.0, 3.0) size 0.91..1.38 of the old picture
RB x_captured_tank ... off=(1.0, -7.0) size 0.65..1.18 of the old picture
RB x_refit_ifv ... off=(-1.0, -7.0) size 0.64..1.20 of the old picture
[g12_fit --default] ANIM12_CHECK group=g12_fit units=5 ok=5 skip=0 unarmed=2 fail=0
[g12_fit --hd] HD12_CHECK group=g12_fit units=5 ok=5 skip=0 upscaled=0 fail=0
[g12_fit --motion] MOTION12_CHECK group=g12_fit units=5 ok=5 fail=0 walker=0 wheeled=1 tracked=4 spin=0 armed=3
[g12_anim --default] ANIM12_CHECK group=g12_anim units=2 ok=2 skip=0 unarmed=0 fail=0
[g12_anim --hd] HD12_CHECK group=g12_anim units=2 ok=2 skip=0 upscaled=0 fail=0
[g12_anim --motion] MOTION12_CHECK group=g12_anim units=2 ok=2 fail=0 walker=0 wheeled=0 tracked=2 spin=0 armed=2
```
No RB_EDGE line in the last build of any unit (run3 for hunter, MLRS, cargo, mule; run5 laser and IFV; run6 captured).

Recoil at 1x, side row 3, pixels changed from idle (>40 levels): hunter 105 / 131 / 137 / 37 over fire12_0..3,
captured 145 / 219 / 90 / 8, IFV 99 / 192 / 110 / 76, laser 232 / 144 / 58 / 39, so each set fires and returns.

Still weak / not verified:
- Hull rock on the suspension is the pipeline's body pitch: at 0.025 rad it moves the hull bottom by at most 1 px at
  1x; larger values pushed the captured tank out of the cell. Barrel travel is 3 to 4 px for the captured tank and
  about 2 px for the IFV and hunter.
- The captured tank and IFV are still under 0.75 on rows 1 and 5 (see above).
- The laser beam is clipped by a fixed pixel budget from the aperture; on rows where it points away it is short.
- The 2x surface detail was not re-examined by eye in this lane (HD12 passes); new 2x detail only on the laser head
  (fan guard bars, yoke bolts, head seams). Damage was looked at on the captured tank and IFV strips only.
- Web: one search (Skyranger 30 HEL / HEL MD beam director), no page fetch; the director layout is from the search
  summaries.
