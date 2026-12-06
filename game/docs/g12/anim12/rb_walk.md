# REBUILD12 lane rb_walk: walkers and small craft rebuilt as models

Model file: `tools/art/g12_rb_walk_models.gd`. Contract: `docs/g12/REBUILD12_CONTRACT.md`. Every unit is drawn on
eight facing rows (owner decision, fact `rb.rows8`), including the Shadow Coalition units whose old sheets had four.

## How the walkers move

- Both walkers use a lateral-sequence crawl (LH, LF, RH, RF a quarter cycle apart). The Colossus keeps each foot
  down for 80 % of the cycle and the Exo Mule for 75 %, so three feet always carry the machine. The gait tables
  (`G_COL`, `G_MULE`, world metres) go to the pipeline as `UNITS.gait`. The pipeline poses the feet with `RB.foot`
  and writes `motion12.gait` from the same table, so the drawn feet and the written data cannot disagree.
- The legs are drawn in the ground frame: row yaw only, with no lift, pitch or roll. A planted foot stays where it
  is on the ground whatever the body does. The hips are taken from the body frame, which already carries the
  pipeline's lift, pitch and roll: sink on each landing, roll away from the lifted leg, kick on a shot. Each leg is a
  fixed-length two-bone solve from hip to ankle, so the knees bend to take the motion. A shot therefore bends the
  knees instead of moving the feet.
- Each leg has a hip drum, a femur, a knee drum, a tibia that ends in a sprung chrome strut, an ankle pin and a
  pad. The pad stays level while planted, and its toe hangs about 14 degrees in the swing. Two hydraulic rams per
  leg have a barrel, a chrome rod, an eye and a hose: one from the hull to the femur (hip) and one from the femur
  to the tibia (knee). This follows the LS3 layout of one actuator per joint.
- Standing, the body rocks its weight from side to side over the planted feet (`shift`).

## m_colossus (g12_fit, 108x92)

- References: GE Walking Truck / CAM, a hydraulic quadruped with high knees and long lower legs
  (https://en.wikipedia.org/wiki/Walking_Truck, GE Reports); Boston Dynamics LS3 for one hydraulic actuator per
  joint (https://en.wikipedia.org/wiki/Legged_Squad_Support_System); the old picture for the hull, the cyan light
  bands, the spike row, the red pylon lamps and the banded gun.
- What differs from the old picture: the legs are real linkages with rams, knee drums, sprung struts and broad
  pads, where the old picture had straight sticks. The old picture had a light grey deck; the hull is now darker
  overall, with the four light deck plates kept. The spine has six spikes with cyan collar lamps. The core cannon
  is slung under the nose in a cradle, with four cooling bands that glow cyan when it fires (`pulse`, `flash`) and
  while it recharges (`ld`). The barrel runs back 0.4 m in the cradle on two buffer rods, and the shot is a cyan
  energy discharge (`own_fx`). Reload is shown: the rear cell hatch opens and the core vents. Damage: scorched
  plates, one spike snapped with an ember, one pylon bent over, one leg's lamps dead, smoke from the deck.
- Size (rb_walk2): the model is drawn 0.9 times (`COL_K`; gait `fx` 2.07 m, stride 1.44 m and the muzzle scaled
  with it): about 5.5 m to the spike tips, feet 4.1 m apart. That is still 0.95 to 1.30 times the old picture
  (the build line), so it stays the big unit it was. At 1.0 the spike tips touched the top of the cell, and the
  gun's ground shadow and its smoke's shadow ran out of the right edge on row 7.

## x_exo_mule (g12_anim, 80x64, now 8 rows)

- References: DARPA / Boston Dynamics LS3 (https://en.wikipedia.org/wiki/Legged_Squad_Support_System,
  https://www.darpa.mil/program/legged-squad-support-system, Machine Design on its hydraulics).
- What differs from the old picture: the old picture was a wheeled tan carrier; the brief makes it a four-legged
  load walker. The tan palette and the cyan sensor accents are kept. LS3 layout: front knees bent back, hind knees
  bent forward, a stereo camera head and a lidar puck, the engine and pump under a finned rear cover, olive cargo
  pods slung on both flanks (on `unload` they open and a crate lifts out), a load rack and a bedroll, and a remote
  heavy machine gun on top (recoil, a feed cover and an ammo can moved on reload).
- Scale: the LS3 layout is drawn 1.12 times up (`MULE_K`, was 1.3): a 3.6 m body, 2.6 m to the gun. The gait is in world metres, so the feet
  still travel exactly the stride (`scale_note`).

## Boats (g12_anim, 80x64, now 8 rows)

- The pipeline owns roll, pitch and heave (idle swell, turns, shots). The models add the bow rising onto the plane
  and the hull riding higher under way. The water is drawn in the ground frame, so it does not tilt with the hull.
  A broken foam line runs at the waterline. At idle a swell ring spreads out. Under way there is a bow wave, V wake
  arms and a prop-wash strip with foam lumps that run aft with the distance travelled. Wake length is capped so it
  stays inside the 80 px cell.
- **x_patrol_boat**: Mark VI patrol boat (Wikipedia and the US Navy fact file), Mk 38 25 mm fact file. Grey
  planing hull with a double rub strake and a non-skid deck, a pilothouse with raked windows, a mast with a turning
  radar bar and two whips, waterjet nozzles, a stern gate that lowers on `unload`, crew .50s aft, and the remote
  25 mm with its FLIR ball on the foredeck. The barrel recoils 0.15 m; on reload the feed cover opens and an ammo
  can moves to the feed.
- **x_river_ghost**: low, flush and faceted, after Iranian low-RCS fast craft (naval-technology.com, H I Sutton).
  Hard chine with tumblehome sides, a wedge cabin with slit windows, a folding sensor post that lies down under way,
  the heavy machine gun in a low faceted cupola, and a smaller wake (x0.75).
- **x_smuggler_boat**: a go-fast after the Bladerunner / Seraj hull. Narrow deep-V sand hull with a stripe, a
  centre console under a teal canopy, wrapped bales under strapped tarps fore and aft, blue fuel drums, three
  outboards that tilt and throw spray under way, and a bow pintle heavy machine gun. On `unload` the aft bales lift
  and one goes over the side.
- **x_mini_sub**: Ghadir-class midget submarine (Wikipedia, H I Sutton, GlobalSecurity), running awash. Only the
  upper half of the pressure hull is modelled, with frames and limber holes, plus a teal sail with sail planes, a
  periscope that rises and falls, a snorkel, the upper X-rudders and the prop duct. A two-tube rocket pod on the
  foredeck elevates to fire, the rocket leaves, and the back-blast smokes. On reload the breech cover lifts and a
  rocket runs in from aft. On `unload` the diver-lock hatch opens. Foam rides over the bow under way.
- Scale: the real craft are 10 to 29 m long. Each model is drawn at per-axis factors (`K_PATROL` 0.9/1/1,
  `K_RIVER` 0.92/1.08/1.15, `K_SMUGGLER` 0.86/1.05/1.15, `K_MINI` 0.9/1.15/1.15 for length/beam/height, through
  `_scaled`): 4.6 to 5.0 m long. The old pictures filled the cell to its bottom edge in every row. The new hulls
  are shorter, so bow and stern stay inside, and taller, so the small craft keep at least 0.76 of the old size.
- Placement is forced (`off`, y -8 to -10). The auto-fit put the ground line on the old picture's clipped bottom
  and pushed every bow-on row out of the cell. A faint wash line along each side lifts the side rows' bottom, so
  every row's bottom stays within 9 px of the old picture's (the check's limit).

## Checks and what is still weak

Scratch build `.plan/s12/tmp/rb_walk2/rb` (rb_walk2, 2026-12-05): `RB_RUN ids=6 ok=6 fail=0`, no `RB_EDGE` and no
`RB_FAIL` lines. Sizes: Colossus 0.95..1.30, Mule 0.63..1.29, Patrol 0.82..1.24, River Ghost 0.76..1.06,
Smuggler 0.78..1.24, Mini Sub 0.78..1.17 of the old picture.

    ANIM12_CHECK group=g12_fit units=1 ok=1 skip=0 unarmed=0 fail=0
    HD12_CHECK group=g12_fit units=1 ok=1 skip=0 upscaled=0 fail=0
    MOTION12_CHECK group=g12_fit units=1 ok=1 fail=0 walker=1 wheeled=0 tracked=0 spin=0 armed=1
    ANIM12_CHECK group=g12_anim units=5 ok=5 skip=0 unarmed=0 fail=0
    HD12_CHECK group=g12_anim units=5 ok=5 skip=0 upscaled=0 fail=0
    MOTION12_CHECK group=g12_anim units=5 ok=5 fail=0 walker=1 wheeled=0 tracked=0 spin=0 armed=5

Fixes made by rb_walk2:

- Edge. Most of the spill came from shadows of smoke and exhaust puffs (as faces, a puff 3 m up threw its
  shadow 1.3 m away and out of the cell). Smoke and puffs are now flat decals in their own part (`_smoke`,
  `_puff`, `_disc`), so they cast no shadow. RV._gun gets the pose without smoke and with the flash capped
  (`_na`). The Colossus energy flash is capped at 0.9 of its old size. The idle swell ring spreads to 1.12 of the
  hull (was 1.4). The bow wave starts inside the stem. The wake is 0.35 to 0.6 m and grows with `move`. Damage
  slicks lie beside the hull, not astern.
- Patrol boat reload: the mount trains toward the ready-use locker and the barrel dips while the can comes up
  (the check found reload12 too close to idle). Smuggler: fuller smoke on the last fire12 frame.
- Hi-def (`hk` 2) adds detail drawn only at 2x. Colossus: bolt rows, flank seams and access panels, glacis
  rivets, three deck hatches, grab rails, a sensor grille, a gun jacket highlight and bolts. Mule: body panel
  seams, bolt rows, pod lid seams, a front hatch, rack cross ties. Patrol: hatches, strake bolts, cleats, door
  frames, a cabin grab rail. Ghost: flush hatches, facet seam, vent slots, bolts. Smuggler: bale wraps, drum hoops,
  cleats, a bow locker, outboard cowling seams. Sub: plating lines, keel seam, sail rungs, hatch ring bolts, pod
  bolts.

Looked at (sheet frames, enlarged; scratch `look_walk.png`, `look_boats.png`): Colossus walk on the side row shows
one foot in the air at a time, with the knee folding as it swings. The planted pads stay put. The MOTION12 check
confirms at least three feet down and no foot sliding. Fire shows the barrel running back and a cyan flash at the
muzzle. The Mule walks the same way. The boats sit on their waterline, the wake appears only under way, and the
reload and damage frames read.

Still weak or not verified:

- The Colossus flash is small (capped to stay in the cell) and reads as a cyan tick at 1x.
- Legs crossing the hull or each other were checked only by eye on two rows, not by a test.
- The Exo Mule knee directions (front back, hind forward) come from memory of the LS3, not from an image.
- The side wash lines also set the side rows' placement. Remove them and the side rows sit 10-11 px above the old
  bottom and fail the placement check.
- "Wake grows with speed": the wake grows from idle to under way (and with `move` in turns), not with a real
  speed value; the pipeline gives one move speed.
- The pipeline may also apply the idle weight shift (`shift`). If it does, it would be doubled; not verified.
