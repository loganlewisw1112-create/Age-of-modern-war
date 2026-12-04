# ANIM12, lane `fit`: groups `g12_fit` (vehicles) and `g12_anim`

Generators: `tools/art/g12_fit.gd` (12 vehicle entries) and `tools/art/g12_anim.gd` (24 entries). The part animator
is in `tools/art/g12_anim.gd` (section `ANIM12`, function `anim12`); `g12_fit.gd` calls it on its finished sheet.
The infantry entries, buildings and icons of `g12_fit` are not touched by this code.

## Method (every unit)

All 36 units are owner-approved older pictures. In `g12_fit` a modelled fitting is laid over the picture, so the
fitting moves as a rigid part of the hull. No unit has a full model behind it, so no frame is a re-render with a pose.
Instead, the approved `idle` cell of each facing row is split into parts and each part is moved on its own:

| Part | How it is found | Stays still in |
|---|---|---|
| ground shadow, rotor disc | translucent pixels | every frame |
| running gear (tracks, wheels) | lowest 28 % of the silhouette | every frame (only its tread pattern moves) |
| legs (walker) | lowest 45 % of the silhouette, split into four by fore/aft and left/right | per leg |
| hull | everything else | - |
| weapon | a capsule from the muzzle point back along the barrel axis (muzzle point from the G6.1 flash; snapped to the barrel tip when it lies off the picture; for a truck rocket pod, the front face of the dark launcher box) | - |

Frames added after all old columns, team mask moved with its pixels (cleared under flash, smoke, dust, foam):
`idle12_1 idle12_2 move12_0..3 fire12_0..2 reload12_0..1 turn_l12 turn_r12` (unarmed units have no fire/reload).
`anim61`: `idle12 = [idle, idle12_1, idle12_2]`, `move12` (4), `fire12` (3), `reload12` (2), `turn_l12`, `turn_r12`.
Walker: `move12_tile = 1.0`. Unarmed units carry `anim12_unarmed: true`. A moved part never lands on the cell border.

### What moves, by kind

- **Tracked / wheeled** (`track`, `wheel`). Idle: hull lifts 1 px on its suspension against the planted gear (engine
  shake), exhaust puffs from the rear deck. Move: the tread pattern on the track or wheel band runs one quarter of a
  link pitch a frame (4 phases = one pitch), the hull bounces on the road wheels (0 / -1 px), dust thrown off the rear
  of the tracks, exhaust. Turn: hull leans out of the turn (shear, more at the roof than at the gear), the inside
  track/wheels hold their phase while the outside ones run on.
- **Boat**. Idle: heave and a slow pitch, ripples at bow and stern. Move: hull pitches bow-up / level / bow-down / level,
  a foam V trails from the stern with its crests stepping back each frame, bow wave. Turn: roll and the wake swung out.
- **Helicopter** (`heli`), **tilt-rotor** (`tilt`), **ducted fan** (`fan`), **quad-rotor** (`quad`). Rotor blades
  drawn at the hub in four phases of one blade interval (they keep turning in every set); body bobs against its ground
  shadow; forward flight pitches the nose down. Hubs: centre of the translucent rotor disc; for rotors drawn opaque,
  over the middle of the span (the old blades stay, the new ones read as motion); tilt-rotor at the two wingtip
  nacelles; fans at the orange duct rims; quad at the four arm tips.
- **Jet** (`jet`). Exhaust plume length changes with thrust; red / green navigation lights and a white tail strobe blink.
- **Prop drone** (`prop`). Pusher propeller at the tail in four phases, navigation lights.
- **Hover** (maintenance drone). Bob over the shadow, cyan lift glow pulses, tilts into travel.
- **Walker** (`walker4`, Colossus). Crawl gait, one leg in the air at a time in the order left fore, right hind,
  right fore, left hind; the three planted feet sweep back under the body so they do not slide; body rises a pixel
  between steps; idle shifts weight sideways and pulses the cyan lights.

### Weapons (fire12 = shot, overshoot, settle; hull rocks back, forward, level on ground units and boats)

- **gun**: barrel slides back 2 px along its axis then runs out; muzzle flash, smoke. Reload: gun lifts to the loading
  angle and back, breech fumes, spent stub case on the deck.
- **mg** (MG, autocannon, flak, door guns, the recovery truck crew weapon): 1 px recoil cycle with a flash every frame
  of the burst, brass ejected to the side. Reload: gun tipped up, feed cover raised, belt drawn through one link pitch,
  hot-barrel smoke.
- **rocket**: no recoil; flame at the tube mouth, round leaving, backblast and smoke at the rear. Reload: launcher
  lowered to the reload angle, empty tubes dark, new rounds showing.
- **mortar**: tube slides down into the baseplate, truck squats, flash, smoke column. Reload: bomb held over the
  muzzle then let go into the tube; tube re-laid.
- **recoilless**: front flash and large backblast, no recoil. Reload: breech swung open, round in, breech shut.
- **beam** / **rail**: emitter glows, beam line, cyan hull lights flare; rail also recoils 1 px. Reload: capacitor
  recharge glow on the emitter root, hull lights dim then return, coolant vapour vented from the rear deck.

Modelled on general knowledge of the machines (track link travel and road-wheel bounce, hull pitch on firing,
tank guns returning to a loading elevation, pintle-MG feed cover and belt, MLRS launcher lowered to reload,
mortar drop-firing, recoilless backblast, rotor blade phases, crawl gait). No web search was run in this lane, so
none of this was checked against a source.

## Per unit

| Unit | Group | Kind / weapon | Sets | Notes |
|---|---|---|---|---|
| a_laser_tank | g12_fit | track / beam | idle move fire reload turn | fitting fins and beam drum ride with the hull |
| a_mlrs | g12_fit | track / rocket | all | |
| a_ugv | g12_fit | track / gun | all | |
| g71_hunter_tank | g12_fit | track / mg | all | weapon is the belt MG (g71_mg_belt) |
| g71_ugv_mg | g12_fit | track / mg | all | |
| g8_b_cargo_carrier | g12_fit | track / none | idle move turn | unarmed |
| g71_robot_mule | g12_fit | wheel / none | idle move turn | unarmed |
| m_colossus | g12_fit | walker4 / rail | all | crawl gait; on facings where the cannon points at the viewer the weapon capsule takes a strip of the front |
| a_g71_conductor | g12_fit | heli / rail | idle move fire reload | radar disc and mast stay in front of the blades |
| a_transport_gunship | g12_fit | heli / mg | idle move fire reload | door guns |
| g7_a_strike_drone | g12_fit | quad / none | idle move | unarmed in its definition (no weapon) |
| cn_vanta_b | g12_fit | fan / mg | idle move fire reload | fan hubs from the orange duct rims |
| a_g71_maint_drone | g12_anim | hover / none | idle move turn | unarmed (builder) |
| x_captured_tank | g12_anim | track / gun | all | |
| x_refit_ifv | g12_anim | track / gun | all | autocannon treated as gun recoil |
| x_exo_mule, x_ghost_drone_carrier, x_ghost_runner, x_shock_truck, x_stealth_apc, x_technical_mg, x_technical_aa, x_recovery_truck | g12_anim | wheel / mg | all | recovery truck: crew pistol drawn as a small flash at the stored muzzle point |
| x_technical_mortar | g12_anim | wheel / mortar | all | |
| x_technical_recoilless | g12_anim | wheel / recoilless | all | |
| x_technical_rocket | g12_anim | wheel / rocket | all | muzzle moved to the pod face |
| x_mini_sub | g12_anim | boat / rocket | all | |
| x_patrol_boat, x_river_ghost, x_smuggler_boat | g12_anim | boat / mg | all | |
| x_patron_cas | g12_anim | jet / rocket | all, turn = roll | |
| x_recon_drone, x_stealth_drone | g12_anim | prop / mg | all, turn = roll | |
| x_shock_drone | g12_anim | quad / mg | all, turn = roll | |
| x_silent_rotor | g12_anim | heli / mg | all, turn = roll | blades drawn opaque in the old art; new blades added over them as motion; the stored muzzle sits under the nose by the skids |
| x_stealth_transport | g12_anim | tilt / mg | all, turn = roll | its old bank frames are cut off at the cell edge, so new roll frames are used |

The x_* aircraft are not flagged as aircraft in the manifest, so the check and runtime ask for turn frames; they get a
roll into the turn drawn by part, with rotors still turning.

## Skips

None. `A12_SKIP` in `g12_anim.gd` is empty.

## Known limits

- Part finding is by position and colour, not by a model, so a part boundary can cut through a detail (the gear band
  takes the lowest strip of a dark hull side; a weapon capsule can take hull pixels where the barrel is
  foreshortened toward the viewer).
- Flash, smoke and foam overlays are small (1 to 4 px) at game scale.
