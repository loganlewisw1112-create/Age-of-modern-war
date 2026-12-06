# REBUILD12 lane rb_air8: five aircraft rebuilt as models

Model file: `tools/art/g12_rb_air8_models.gd` (one builder per unit, metres, x forward, y right, z up). Scratch build:
`.plan/s12/tmp/rb_air82/rb/` (lane output only; nothing written under `assets/`). Old-beside-new strips:
`.plan/s12/tmp/rb_air82/rb/strips/<id>.png`; check strips `.plan/s12/tmp/rb_air82/strip/`.
Work by `rb_air8` (models, first build) and `rb_air82` (fixes, hi-def pass, final build and checks).

Shared mechanisms (all five): every rotor, propeller or fan is its own part, drawn at `rot` in the body picture and
alone (`spin_only`) or as blur streaks (`spin`) for the MOTION12 spin layer, seamless over one blade interval; tail
rotors turn three times as fast as the main rotor. When both `spin` and `spin_off` are given, `spin` wins (this was the
cause of the first build's "spinning part shows on 0 of 8 facing rows"). Helicopter blades stop and droop with yellow
painted tips when `landed`. `damaged` adds soot scorches, shot holes and an engine smoke plume. Body lift / pitch / roll
/ yaw come from the pipeline and are not applied by the models. Flying height: each model keeps the old picture's
height over the pivot (`ALT`); the pipeline writes the separate aircraft shadow sheet, so landed cells no longer carry
the old in-cell shadow (the runtime shadow sits under the aircraft instead).

Hi-def (`a.hk == 2`, `_hd()`): each unit has its own `_xx_hd` pass drawn only on the `@2x` sheet: rivet rows, access
panel outlines, intake / cooling grilles, exhaust staining, glazing frames and canopy sills, white hull / tail numbers
and small hazard markings. At 1x these would be single noisy pixels, so they are left out there.

## a_transport_gunship (g12_fit, heli, mg)
- References: Mil Mi-24 / Mi-35 Hind (Wikipedia Mi-24; FAS Mi-24 page; Czech Army Mi-24/35 page) - five-blade main
  rotor, three-blade port tail rotor, stepped tandem bubble canopies, stub wings, 8-troop cabin with split doors,
  retractable gear.
- Scale: 0.56 of true size (`scale_note`): a 17.5 m Hind with a 17.3 m rotor would be 171 px long and not fit the old
  105x83 cell; 0.6 still cut move12 row 7 at the cell edge.
- Differs from the old picture: the old was a generic twin-pod gunship; the new is longer and slimmer with the Hind
  layout: chin 4-barrel MG turret (recoil, spent cases), door gun in the cabin window, two rocket pods and two ATGM tubes
  a side, split clamshell doors open in `unload` with two troops stepping down, sling load and bare-hook frames, gear
  retracted in flight and down only when landed. Light grey and smoke-glass palette sampled from the old sheet; team
  colour on the stabiliser and fin band as before.
- Hi-def: rivet rows on cabin and boom, avionics hatches, dust-filter grilles, cooling louvres, exhaust soot on the
  rear fuselage, canopy frames, white side number, wing walkway edge, red/white tail rotor warning bands.
- Still weak: door troops are simple blocks; at 0.56 the rotor disc is smaller than the old drawn disc.

## cn_vanta_b (g12_fit, fan, ac) - the 208x144 sprite
- References: Bell X-22A (Wikipedia; aerospaceweb) - four tilting ducted fans, two mid-body and two at the tail;
  game definition AIRV7 (`content/g7/defs_g7_vanta.json`): 14 m faceted rotorless attack craft, 30 mm chin cannon.
- Scale: true scale (1.0); size 0.64..1.08 of the old picture.
- Differs from the old picture: faceted hex-section hull with chine lines, tandem blue canopy, twin canted fins with
  the team panel, two exhaust stacks with hot rims, four ducts with stator vanes, hub and 7-blade fans that spin (ducts
  tilt forward 0.45 rad with `move`), chin 30 mm cannon with recoil and smoke, ventral searchlight, missiles under the
  side pylons, gear legs down only when landed (pads tucked in flight). Olive-sand palette sampled from the old sheet.
- Hi-def: 44 rivets along the upper and lower facets, crew and engine access panels, side intake grilles, soot behind
  the stacks and heat-discoloured stacks, canopy frames and sill, white hull number, duct lip rivet rings, amber duct
  hazard marks, spine seams.
- Still weak: the fans read as horizontal lift fans where the old picture drew them more edge-on.

## a_g71_conductor (g12_fit, heli, ac)
- References: Boeing AH-64E Apache Guardian / Longbow (army.mil; armyrecognition.com; army.mod.uk) - four-blade rotor,
  four-blade tail rotor, Longbow radar above the rotor, chin gun, stub wings, fixed tail-wheel gear; game definition
  (`content/g71/defs_g71_fires.json`): command gunship, chin rotary railgun, side cannon, missile cells, laser CIWS,
  flares; the old fitting's RADAR DISC ABOVE THE ROTOR and AERIAL FARM.
- Scale: 0.6 of true size (`scale_note`): a 17.7 m AH-64 with a 14.6 m rotor would not fit the old 97x79 cell.
- Differs from the old picture: Apache layout with stepped tandem canopy, 3-barrel chin railgun with coil rings whose
  barrel cluster turns as it fires, missile cell launchers (loaded cells show ochre in reload) and missile rails on the
  stubs, port-tip side cannon with its own flash, laser CIWS turret, aerial whips that sway, flare dispensers, fixed gear.
- Hi-def: rivet rows, avionics bay doors, engine intake grilles and nacelle louvres, suppressor soot on the boom, canopy
  frames and sill, white tail code, radome panel spokes and rim.
- Still weak: at 0.6 scale the aerials are single pixels at 1x; the old sheet touches the cell edge in many frames
  (RB_EDGE), the new does too in the same frames, but no ANIM12 frame is cut more than its idle.

## g7_a_strike_drone (g12_fit, quad, unarmed in the pipeline)
- References: SkyFall Vampire heavy bomber multirotor (mod.gov.ua; euromaidanpress.com) - carbon arm frame, underslung
  release with several grenades dropped one per pass; game definition (`content/g7/defs_g7_drones.json`): strike_drop
  drone, 4 grenade drops; old fitting TWIN TAIL FINS, UNDERSLUNG MUNITION.
- Scale: true scale; size 1.00..1.38 of the old picture.
- Differs from the old picture: carbon X frame with four counter-rotating two-blade props in guards, long fuselage with
  the old twin canted fins, gimbal camera, nav lights, rack of four grenades; `release` drops one, `trail` shows it
  falling with a streak and the open claw.
- Hi-def: carbon highlight on the arms, hull seam and rivets, battery vents, lens glint.
- Still weak: weapon is `none` in the pipeline (the drop is a pose, not a fire12 set); the falling grenade is small.

## a_g71_maint_drone (g12_anim, quad, beam)
- References: PRODRONE PD6B-AW-ARM (newatlas.com; dronelife.com) - multirotor with two robotic arms; game definition
  (`content/g71/defs_g71_defences.json`): turret maintenance drone; old picture: dome core with cyan band, four raised
  rotor pods, green repair cross.
- Scale: true scale; size 0.68..1.07 of the old picture.
- Differs from the old picture: same dome, cyan band, raised pods and green cross, plus two tool arms (welding torch,
  gripper) folded under the core. Work / fire12: the arms reach out to the turret (reach follows `rec`), cyan repair
  beams, a flare and sparks on the work point, weld smoke rising as the arms fold back, settled by the last frame.
  Reload12: the cap magazine hatch opens and a gas cartridge travels to the torch arm, which swings up to take it.
  Walk frames: hover drift (bob and lean into travel). The beam work point is at 1.35 m forward (was 1.9 m, which cut
  fire12 at the cell edge on rows 0 and 1).
- Hi-def: dome panel seams, band rivets, cooling vent, hazard stripes on the pod arms.
- Still weak: the arms are thin rods; the cartridge is a few pixels at 1x.

## Checks (final build, `.plan/s12/tmp/rb_air82/rb`)

```
RB_RUN ids=5 ok=5 fail=0 out=C:/Users/logan/Downloads/Age of Modern War/G11.1_Dev/g11_baseline/game/.plan/s12/tmp/rb_air82/rb
== a_transport_gunship 
ANIM12_CHECK group=g12_fit units=1 ok=1 skip=0 unarmed=0 fail=0
== a_transport_gunship --hd
HD12_CHECK group=g12_fit units=1 ok=1 skip=0 upscaled=0 fail=0
== a_transport_gunship --motion
MOTION12_CHECK group=g12_fit units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=1
== cn_vanta_b 
ANIM12_CHECK group=g12_fit units=1 ok=1 skip=0 unarmed=0 fail=0
== cn_vanta_b --hd
HD12_CHECK group=g12_fit units=1 ok=1 skip=0 upscaled=0 fail=0
== cn_vanta_b --motion
MOTION12_CHECK group=g12_fit units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=1
== a_g71_conductor 
ANIM12_CHECK group=g12_fit units=1 ok=1 skip=0 unarmed=0 fail=0
== a_g71_conductor --hd
HD12_CHECK group=g12_fit units=1 ok=1 skip=0 upscaled=0 fail=0
== a_g71_conductor --motion
MOTION12_CHECK group=g12_fit units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=1
== g7_a_strike_drone 
ANIM12_CHECK group=g12_fit units=1 ok=1 skip=0 unarmed=1 fail=0
== g7_a_strike_drone --hd
HD12_CHECK group=g12_fit units=1 ok=1 skip=0 upscaled=0 fail=0
== g7_a_strike_drone --motion
MOTION12_CHECK group=g12_fit units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=0
== a_g71_maint_drone 
ANIM12_CHECK group=g12_anim units=1 ok=1 skip=0 unarmed=0 fail=0
== a_g71_maint_drone --hd
HD12_CHECK group=g12_anim units=1 ok=1 skip=0 upscaled=0 fail=0
== a_g71_maint_drone --motion
MOTION12_CHECK group=g12_anim units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=1
```

Looked at: old-beside-new strips of all five (first build) and the @2x cells of cn_vanta_b and a_transport_gunship
(final build): rivet rows, grilles, glazing frames, gear down when landed, doors open with troops in unload.
Not looked at in the final build: @2x cells of the conductor and the two drones (checked by HD12 only).
