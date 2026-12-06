# REBUILD12 lane rb_xair: six Shadow Coalition aircraft rebuilt as models

Model file: `tools/art/g12_rb_xair_models.gd` (one builder per unit, metres, x forward, y right, z up). Scratch build:
`.plan/s12/tmp/rb_xair/rb/` (lane output only; nothing written under `assets/`). Old-beside-new strips:
`.plan/s12/tmp/rb_xair/rb/strips/<id>.png`; check strips `.plan/s12/tmp/rb_xair/strip/`.

Shared (all six): Shadow Coalition low-observable palette sampled from the old sheets (charcoal skin 50..66, slate
wing 92..104, gold-tinted metallised canopies, near-black RAM edges; no purple). Team colour stays where the old
pictures had their single team spot: a small panel on the spine / upper centre (plus fin or tail panels on the crewed
aircraft). Every rotor and propeller is its own part, drawn at `rot` in the body picture, alone for `spin_only` and as
blur streaks for the `spin` layer; blades stand still (and droop on the big rotors) when `landed`. Parts seen edge-on
(nose propeller, fenestron fan) are drawn with both face normals so the spin layer shows from every facing. The two
jets have no spinning part: their engine glow flickers with `exh` / `t` and grows a heat plume with `move`. Gear is
drawn only when `landed`. `damaged` adds soot scorches, shot holes and an engine smoke plume; `hit` (damaged 0.5) adds
the strike's spark. Control surfaces follow `turn` (elevons, ailerons, rudder, split drag-rudders), so the bank and
turn frames show the mechanism as well as the pipeline roll. Hi-def (`hk == 2`): sawtooth (serrated) panel and door
edges, rivet rows, access panels, exhaust staining, low-visibility grey numbers, lens glints.

Flying height: each model flies `ALT` metres (model metres, before the unit scale) above its ground point so the
aircraft sits over its shadow about as high as the old picture did. The ground shadow is drawn by the pipeline inside
the cell (board need / fact `rb.air_shadow`, lane rb_core2); the model's own interim shadow is switched off
(`SHADOW_IN_MODEL := false`) so it is not doubled.

## x_patron_cas (jet, rocket)
- References: Su-25 Frogfoot class (CAS role and layout: low swept wing with many pylons, single fin); F-35A
  low-observable shaping (chined faceted nose, chin EOTS window, caret intakes, internal bay doors, internal gun behind
  a flush door) from af.mil fact sheet, lockheedmartin.com/eots, twz.com. Su-25 is from general knowledge; no Su-25
  page was opened this session.
- Scale: 0.36 of true size (`scale_note`): a 15 m jet with a 12.4 m span would be about 150 px across.
- Differs from the old picture: faceted chined fuselage, gold canopy, caret intakes, swept delta with RAM leading edge,
  elevons and rudder that deflect with `turn`, all-moving tailplanes, serrated nozzle with a hot glow, chin EOTS, four
  underwing missiles on pylons (the inner left one launches in fire with its motor flame and smoke trail), wingtip
  missiles that slide onto their rails in reload while the dorsal gun-ammunition door opens and the belt runs in,
  belly bay doors, gear only when landed.
- Still weak: at 0.36 the missiles are one pixel thick at 1x; reload of an aircraft in flight is a game convention.

## x_stealth_transport (tilt, mg)
- References: Bell V-280 Valor (aerocorner.com, vertipedia.vtol.org, Wikipedia): three-blade 10.7 m proprotors at the
  wing tips, fixed engines with only the proprotor pylon tilting. The rear ramp and H-tail are kept from the old picture
  (its identity line names them); the V-280 itself has side doors and a V-tail.
- Scale: 0.24 of true size (`scale_note`): 21 m across the turning rotors would be over 200 px.
- Differs from the old picture: faceted box cabin with sponsons, cabin windows, nose 12.7 mm turret that turns with
  `scan` and recoils, high wing with the team panel, tip engines with glow, proprotor pylons that tilt forward 0.4 rad
  in flight and stand vertical when hovering / unloading / landed, H-tail. `unload`: ramp down, upper door up, fast
  rope with one trooper on it and the next on the ramp.
- Still weak: smaller than the old picture (0.56..0.86) to keep the rotor discs inside the cell when they tilt; the
  troopers are blocks.

## x_silent_rotor (heli, mg)
- References: RAH-66 Comanche (Wikipedia, man.fas.org, army-technology.com): faceted fuselage, five-blade main rotor
  for low noise, canted fantail, T-tail, chin three-barrel gun, internal bays whose doors open out as stub wings with
  the weapons on them, retractable tail-wheel gear.
- Scale: 0.37 of true size (`scale_note`): a 14 m helicopter with an 11.9 m rotor would be about 140 px.
- Differs from the old picture: five-blade rotor on a faired hub, eight-blade fenestron fan in its duct turning three
  times as fast, tandem gold canopy, IR-suppressed downward exhaust slots on the boom, chin gun whose barrel cluster
  turns and recoils with spent cases, nose sensor. `gunship` (the old stub-gun-pod frame): both bay doors swing out as
  stub wings carrying a gun pod and two missiles each. Gear (two mains, tail wheel) down only when landed; the old
  skids are gone because the Comanche has retractable wheels.
- Still weak: smaller than the old picture (0.73..0.87) so the tilted rotor disc stays in the cell in move frames.

## x_stealth_drone (jet, mg)
- References: Northrop Grumman X-47B (Wikipedia, naval-technology.com, globalsecurity.org): tailless kite flying wing,
  dorsal intake, flat shielded exhaust, internal bays, tricycle gear. Sized as a 2.8 m tactical flying wing to match
  the game unit (radius 0.35) and the old picture.
- Scale: true scale (1.0).
- Differs from the old picture: kite planform with the W trailing edge, blended hump, dorsal intake, flat glowing
  exhaust, RAM leading edges, split drag-rudders that open on the side it turns to, chin gun blister, ventral bay
  doors. Reload: ventral doors open, the dorsal magazine hatch lid lifts and a cassette is lowered into it.
- Still weak: small at 1x (about 29 x 18 px); most detail reads only on the @2x sheet.

## x_shock_drone (quad, mg)
- References: Duke Robotics TIKAD (newatlas.com, techcrunch.com, suasnews.com): armed multirotor with eight rotors and
  a stabilised robotic gimbal carrying a rifle that soaks the recoil.
- Scale: true scale (1.0); about 3.3 m across the rotor tips (heavy-lift X8 class).
- Differs from the old picture: same X frame, now four carbon arms each with a coaxial counter-rotating rotor pair
  (eight rotors), faceted pod with battery packs, datalink mast, nav lights, landing legs, and a two-axis gimbal under
  the nose carrying a short rifle with optic and magazine; the gimbal pitches with the recoil, cases fall, and reload
  drops the old magazine and brings a new one.
- Still weak: rifle and gimbal are two or three pixels at 1x.

## x_recon_drone (prop, mg)
- References: AeroVironment RQ-20 Puma AE (Wikipedia; AeroVironment datasheet): 2.8 m span, 1.4 m long, high wing,
  single nose tractor propeller, gimballed EO/IR payload under the fuselage, deep-stall belly landing.
- Scale: true scale (1.0).
- Differs from the old picture: slender pod and boom, high wing on a pylon with dihedral tips and ailerons that move
  with `turn`, conventional tail, two-blade nose propeller that spins (the old picture had none), EO/IR ball that turns
  with `scan`, small gun under the nose; reload opens a top hatch and lowers an ammunition box in; belly skid when
  landed.
- Still weak: the propeller is enlarged a little (0.72 m disc) so it reads at 1x; tiny at 1x overall.

## Checks
Final build `.plan/s12/tmp/rb_xair/rb` (build 8, all six ids, after `SHADOW_IN_MODEL := false`):

```
RB x_patron_cas mesh g12_rb_xair_models.gd kind=jet weapon=rocket cell=80x64 frames=24 (old 7) off=(4.0, -8.0) size 0.66..0.91 of the old picture (0.6..1.5 allowed)
RB x_stealth_transport mesh g12_rb_xair_models.gd kind=tilt weapon=mg cell=80x64 frames=26 (old 8) off=(1.0, -6.0) size 0.56..0.78 of the old picture (0.6..1.5 allowed)
RB x_silent_rotor mesh g12_rb_xair_models.gd kind=heli weapon=mg cell=80x64 frames=26 (old 8) off=(1.0, -8.0) size 0.59..0.87 of the old picture (0.6..1.5 allowed)
RB x_stealth_drone mesh g12_rb_xair_models.gd kind=jet weapon=mg cell=80x64 frames=25 (old 7) off=(4.0, 2.0) size 0.76..1.25 of the old picture (0.6..1.5 allowed)
RB x_shock_drone mesh g12_rb_xair_models.gd kind=quad weapon=mg cell=80x64 frames=25 (old 7) off=(0.0, 4.0) size 0.80..1.15 of the old picture (0.6..1.5 allowed)
RB x_recon_drone mesh g12_rb_xair_models.gd kind=prop weapon=mg cell=80x64 frames=25 (old 7) off=(1.0, 1.0) size 0.71..1.42 of the old picture (0.6..1.5 allowed)
RB_RUN ids=6 ok=6 fail=0 out=.plan/s12/tmp/rb_xair/rb
== x_patron_cas 
ANIM12_CHECK group=g12_anim units=1 ok=1 skip=0 unarmed=0 fail=0
== x_patron_cas --hd
HD12_CHECK group=g12_anim units=1 ok=1 skip=0 upscaled=0 fail=0
== x_patron_cas --motion
MOTION12_CHECK group=g12_anim units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=0 armed=1
== x_stealth_transport 
ANIM12_CHECK group=g12_anim units=1 ok=1 skip=0 unarmed=0 fail=0
== x_stealth_transport --hd
HD12_CHECK group=g12_anim units=1 ok=1 skip=0 upscaled=0 fail=0
== x_stealth_transport --motion
MOTION12_CHECK group=g12_anim units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=1
== x_silent_rotor 
ANIM12_CHECK group=g12_anim units=1 ok=1 skip=0 unarmed=0 fail=0
== x_silent_rotor --hd
HD12_CHECK group=g12_anim units=1 ok=1 skip=0 upscaled=0 fail=0
== x_silent_rotor --motion
MOTION12_CHECK group=g12_anim units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=1
== x_stealth_drone 
ANIM12_CHECK group=g12_anim units=1 ok=1 skip=0 unarmed=0 fail=0
== x_stealth_drone --hd
HD12_CHECK group=g12_anim units=1 ok=1 skip=0 upscaled=0 fail=0
== x_stealth_drone --motion
MOTION12_CHECK group=g12_anim units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=0 armed=1
== x_shock_drone 
ANIM12_CHECK group=g12_anim units=1 ok=1 skip=0 unarmed=0 fail=0
== x_shock_drone --hd
HD12_CHECK group=g12_anim units=1 ok=1 skip=0 upscaled=0 fail=0
== x_shock_drone --motion
MOTION12_CHECK group=g12_anim units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=1
== x_recon_drone 
ANIM12_CHECK group=g12_anim units=1 ok=1 skip=0 unarmed=0 fail=0
== x_recon_drone --hd
HD12_CHECK group=g12_anim units=1 ok=1 skip=0 upscaled=0 fail=0
== x_recon_drone --motion
MOTION12_CHECK group=g12_anim units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=1
```

Size note: the three crewed aircraft carry a `scale_note`, so the 0.6..1.5 size rule does not apply to them; they come
out smaller than the old pictures (0.56..0.91) because the old pictures fill and overflow the 80x64 cell, and at the
old size the rotor discs and wings were cut at the cell edge in move / turn frames (RB_EDGE FAILS in builds 2..5).

Looked at: the old-beside-new strips of all six (build 7). Fixed after that: the damage smoke on the three drones was a
blob bigger than the drone (smoke scale halved for small models). Not looked at: the @2x sheets (checked by HD12 only)
and the build 8 strips (only the drone smoke changed). Not verified in the running game.

## After integration (orchestrator, 2026-12-05)

- Larger cells (owner: "Yes, larger cells"): the tiltrotor, the helicopter and the strike jet ask for `"cell": "auto"`
  and are drawn at 0.4, 0.56 and 0.56 of true size (were 0.24, 0.37, 0.36). See `docs/g12/REBUILD12_CONTRACT.md`,
  "Larger cells".
- Ground shadow: all six aircraft ask for `"shadow_sheet": true` and `"off": [0, 0]`. The shadow is no longer inside
  the cell (the game lifted it into the air with the sprite, above the game's own shadow); the pipeline writes an
  eight-facing shadow sheet that the game draws on the ground. This replaces what lines 20 and 21 above say.
