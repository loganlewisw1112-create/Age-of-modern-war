# REBUILD12 lane rb_xwheel: Shadow Coalition wheeled vehicles (group g12_anim)

Model file: `tools/art/g12_rb_xwheel_models.gd`. Scratch build: `.plan/s12/tmp/rb_xwheel/rb/g12_anim` (built with
`tools/art/g12_rb_run.gd`; nothing written under `assets/`). Eight facing rows, cell 80x64, pivot kept.

## Check lines (scratch build, all ten ids, 2026-12-05)

```
ANIM12_CHECK group=g12_anim units=10 ok=10 skip=0 unarmed=1 fail=0
HD12_CHECK group=g12_anim units=10 ok=10 skip=0 upscaled=0 fail=0
MOTION12_CHECK group=g12_anim units=10 ok=10 fail=0 walker=0 wheeled=10 tracked=0 spin=0 armed=9
RB_RUN ids=10 ok=10 fail=0 (last full build b6, then APC and shock rebuilt in b7)
```

## What every unit has (shared mechanisms)

- Wheels: off-road tyre with 18 alternating tread blocks, rim with six holes, hub with six lug nuts and three spokes,
  all turned by `-D / r` (the pattern repeats every third of a turn, `wheel_sym` 3, so `move12` loops cleanly). Front
  axle steers by `steer` (0.55 rad per unit of steer). In a turn the outer wheels turn further than the inner ones.
- Suspension: every wheel rides its own travel from `bump` while moving, with its half-shaft / arm to the frame and a
  damper at 2x. The sprung body heaves and pitches over the bumps and rolls 0.04 rad toward the outside of a turn on
  top of the pipeline's whole-model roll.
- Guns recoil by `rec` (`rec_m` matches the model), muzzle points are on the modelled muzzles, reload poses show the
  mechanism (feed covers, ammunition cans, lids, breech, hatches) and move monotonically through the reload.
- Damage: scorched shot holes with torn rims, crazed glass on the trucks and pickups, engine smoke and a small fire.
- 2x detail (`hk == 2`): panel seams, bolt rows, stake pockets, grille slats, sidewall rings, dampers, jerrycans,
  sand ladders, smoke dischargers, deck boards, cable boxes.
- Team colour: a plate on the lower front door / front side panel, where the old picture's 6-7 mask pixels sit.
- Whip aerials lag the motion (`sway`, `D`), exhausts puff with `exh`.

## Per unit

### x_technical_mg, x_technical_aa, x_technical_mortar, x_technical_recoilless, x_technical_rocket
- Base: Toyota Land Cruiser 79 single-cab pickup, true scale (5.24 x 1.8 m, 3.05 m wheelbase, 0.39 m tyres):
  ladder frame, bonnet, steel bumper and bull bar, snorkel, raked windscreen, side glass, door seams and handles,
  mirrors, side steps, wheel-arch flares, steel tray with tailgate (drops on `unload`, a crewman stands beside it).
  Refs: LC79 dimensions (toyotarwanda.com dealer sheet), LC70 technical fits (Wikipedia J70), technicals in general
  (globalsecurity.org), DShK rear-bed mounts and gun shields (recoilweb.com). Palette: tan (129,121,97) for MG,
  mortar, rocket; grey (76,82,82) for AA and recoilless, as the old pictures.
- MG: DShK 12.7 mm on a pedestal with a tripod brace, improvised slotted shield, finned barrel, muzzle brake, spade
  grips, ammo can; reload lifts the can and opens the feed cover. Roll bar behind the cab.
- AA: ZU-23-2 on a turntable carriage, twin barrels at 26 deg (teal-blued steel, the old picture's barrel colour),
  50-round boxes, sight column, gunner's seat; a small air-search antenna turns on a cab-roof mast (profile "air
  search").
- Mortar: 82 mm on a base plate with bipod and sight, firing over the cab at 60 deg; traverses a little with `scan`;
  `own_fx` blast up the tube axis and smoke; reload: a loader lifts a round from the crates to the muzzle.
- Recoilless: SPG-9-type tube on a tripod riding over the cab roof, PGO-type sight, venturi breech that swings open
  on reload while a loader pushes a round in; fire draws the muzzle flash and the back-blast behind the tray.
- Rocket: Type-63-style 12-tube 107 mm pack on a turntable; fire is a ripple (tubes empty one by one, a rocket in
  flight with flame, back-blast smoke); reload lowers the pack level and a loader slides a rocket into a tube.
- Scale: true. Placement `off` [-1, -7] (auto-fit was -5; lifted 2 px for a 3 px bottom margin on rows 5/6).
- Differs from the old picture: old pictures are flat boxes with no visible cab detail; new ones are a recognisable
  LC79 with the weapon visible. No standing gunner (the old pictures show none); crew appear only to load / dismount.
- Weak: weapons are small at 1x (a 12.7 mm barrel is under 1 px wide); the blue cab glass is brighter than the old
  cyan strip; `unload` row 5 still touches the bottom edge by 1 px (old frame, not tested by the check).

### x_ghost_runner
- Polaris DAGOR-type ultra-light strike vehicle, true scale (4.52 x 1.88 m): tub and nose bonnet, long-travel
  suspension, 0.42 m tyres, roll cage with LED bar, two seated helmeted crew, pintle M2 on the cage, telescopic
  sensor mast with an EO ball that pans (profile "sensor"), spare wheel, jerrycans, sand ladders, two whips.
  Matte black. Refs: army-technology.com DAGOR page, military.polaris.com DAGOR specs.
- Off [1, -6]. Differs: the old picture reads as a closed SUV with a sensor post; the new one is an open strike
  vehicle (what the role "fast light vehicle" and the real class look like). Weak: busier and less blocky than the
  old silhouette; the gunner was removed so the M2 has no one on it.

### x_stealth_apc
- Pandur I 6x6 layout (front axle and a rear pair) under faceted low-observable panels: long glacis, sides sloped in,
  wheel skirts over the upper wheels, shrouded low RWS with a 12.7 mm and sight head, periscopes, hatches, smoke
  dischargers, louvred exhaust. Unload: the two rear doors swing out along the hull sides (Pandur I has two rear
  doors) and two troops stand beside the hull. Ref: Wikipedia Pandur I (6x6).
- Scale 0.94 (`scale_note`): with the old picture's ground line (check allows 9 px) the near end touched the cell
  bottom on the head-on rows. Off [-1, -7].
- Differs: old profile said "troop ramp"; a ramp lowered toward the camera was cut by 18 px on row 5, so it became
  the Pandur's real twin doors. Weak: bottom margin on rows 5/6 is 2 px, not 3.

### x_shock_truck, x_recovery_truck, x_ghost_drone_carrier
- Base: Ural-4320 6x6 (front steering axle, rear tandem, 0.6 m tyres): bonnet and wide front wings, grille,
  two-door cab with split flat windscreen, mirrors, fuel tanks, exhaust stack, mudguards. Refs: Wikipedia Ural-4320.
- Scale 0.78 for all three (`scale_note`): 7.37 m spans 83 px on the screen-horizontal heading, more than the 74 px a
  3 px margin leaves. Off [-1, -7].
- Shock (grey): plate cab with vision slits, ram plough, armoured box with firing ports and slat bars, twin heavy MG
  on a ring pedestal behind a shield (weapon hmg, raid unit); reload lifts the can and opens both feed covers; unload
  drops the box's rear door and an assault man stands beside it.
- Recovery (tan): KET-L-type: deck with a slewing jib crane at the rear (telescopic jib, luffing ram, wire rope and
  hook block that swings), stabiliser legs, underlift tow fork, front winch drum, tool lockers, spare wheel, amber
  beacons. `fire` / `recoil` / `unload` are crane work: jib slews out and luffs down, hook drops, legs go down.
  Ref also: Wikipedia Ural-375 (KET-L). Unarmed (pistol in the data).
- Drone carrier (black): faceted launch box with two hatch pairs over four quad-rotor drones on cradles, RF dome and
  folded datalink mast. Fire: hatches open, one drone lifts off with spinning rotors, hatches close by the end of the
  burst; reload raises a fresh drone on the cradle lift. Refs: twz.com CAEIT 6x6 swarm launcher, twz.com Rheinmetall
  FV-014 truck launch.
- Weak: at 0.78 the trucks are under true scale next to the pickups (5.7 m vs a real 7.4 m); size min 0.60 of the old
  picture; bottom margin on rows 5/6 is 2 px; the recovery jib points forward over the deck where the old picture
  raised it toward the rear (a rear-pointing jib would not fit the cell).

## Not done / not verified
- Bottom margin is 2 px (not 3) on rows 5/6 for the APC and the three trucks: lifting them further breaks the
  check's ground-line rule (row 3/7 bottom within 9 px of the old picture, which includes its shadow).
- Technical `unload` row 5 touches the edge by 1 px (crewman); old frame, not in the check's FAILS.
- Wheel turn speed on the scaled trucks: `D` is not divided by the pipeline's scale, so the wheel turns 1/3 per
  `move12` cycle in model metres; on screen the ground moves 0.78 of that. Not checked in game.
- Not viewed in the running game; only the strips and sheets were looked at.
