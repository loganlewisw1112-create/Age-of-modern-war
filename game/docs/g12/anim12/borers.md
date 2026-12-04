# ANIM12: the twelve MB borers (`g12_borers`)

Generator: `tools/art/g12_borers.gd` (`_plan12`, `_draw12`, `_anim12`). Model: `tools/art/g12_borer_models.gd`
(`POSE` and the posed branches). Every new frame is the model rebuilt with its parts moved; `idle` and every older
frame (`move`, `track_*`, `bore_*`, `worm_*`, `dive_*`, `level_*`, `recoil`, `damaged`) are drawn exactly as before
(the posed code only runs when a `POSE` key is set). New columns follow every old one, same cell and pivot, team mask
on all eight rows.

Check: `ANIM12_CHECK group=g12_borers units=12 ok=12 skip=0 unarmed=10 fail=0`. Strips: `.plan/s12/strips/borers/`.

## Shared by all twelve

| Set | Frames | What moves |
|---|---|---|
| `idle12` | `idle`, `idle12_1`, `idle12_2` | cutter (or auger, drill string) turning one third of a spoke step per frame; status / sensor lamps lit on frame 1; exhaust puff where the machine has a power pack; antenna sway where it has one |
| `move12` | 6 frames (cells up to 135 px) or 4 (over 135 px, and Wraith) | crawler belts: grousers on the top run carried forward, shoe-end plates of the top run moving forward and of the ground run sliding aft (the ground run is still on the ground), the belt climbing the rear idler and running down over the front sprocket, a rolling mark on each road wheel; cutter turning one spoke per cycle (they bore as they go); exhaust; the unit's own working cycle below |
| `turn_l12`, `turn_r12` | 1 each | hull rolled to the outside of the turn on its suspension; inner crawler slowed (phase 0.1), outer crawler running on (0.55) |
| `fire12`, `reload12` | Badger and Watchdog only | see below; the other ten carry no weapon (`anim12_unarmed`) |

`move12_tile` = 4 m / link pitch: one cycle carries the belt one link (0.6 m; Leviathan 0.9 m; Atlas 1.07 m, one
lining ring), so the links do not slide on the ground.

What it is modelled on: crawler running gear (grousers and shoes going round the idler and sprocket; the bottom run
stays still on the ground, the top run moves at twice vehicle speed relative to the ground), and the TBM types the
designs already follow (docs/g12/MB_BORER_DESIGNS.md). No web searches were made in this pass; the mechanisms are the
standard ones for each TBM type.

## Per unit

| Unit | idle12 | move12 | turns | fire12 / reload12 |
|---|---|---|---|---|
| Wraith (microtunnel / pipe-jacking) | crushing cone turns, nose camera lamp, antenna sway | 4 frames: links, cone turning, antenna trailing | roll + crawler speed difference | unarmed |
| Needle (directional drill) | joint marks travel down the turning drill string, camera lamp, antenna sway | 6: links, string turning, sensor-cable reel paying out (spokes on both cheeks turn) | as all | unarmed |
| Viper (auger boring) | auger flights screw round, cab-roof breather puff | 6: links, auger turning, exhaust | as all | unarmed |
| Delver (articulated shield) | dome cutter's button cutters turn, lamp, breather on the tail segment | 4: the travelling side-to-side wave through the three segments, each segment's gripper pads pushing out in turn a third of a cycle apart (inchworm grip), links on every segment | `turn_l12` the chain in its bent design pose, `turn_r12` bent the other way (0.7), half the roll | unarmed |
| Badger (single-shield APC) | cutter turns, roof weapon station traverses (+0.22 / -0.15 rad) | 6: links, cutter | as all | fire: HMG runs back 0.18 m in its cradle with flash, case thrown right, hull pitches up on the suspension then settles (0.018, 0, 0.007); reload (2): station turns its box side to the roof hatch, ammo box slides out on its tray with the lid open and the belt end in the feed tray, then box seated, lid closing, charging handle pulled |
| Striker (thermal-spallation dome) | torch ring and exchanger glow flicker, both exhaust stacks puff, dome turns | 6: links, dome, torch flicker, stack exhaust | as all | unarmed |
| Watchdog (seismic carrier) | weapon station scans (+0.25 / -0.18 rad), listening array lit column sweeps, probe drill flutes turn | 6: geophone legs drawn up off the ground to drive, links, array sweep | legs up, roll | fire: autocannon barrel and muzzle brake run back 0.3 m through the mantlet, flash, case thrown left, smaller rock (outriggers down: 0.012, -0.005, 0.002); reload (2): cradle lifts to the loading angle and a box magazine is offered up from below to the left of the receiver, then seated and the bolt cocked |
| Ironclad (double shield) | disc cutterhead turns, troop-cabin pack exhaust | 4: double-shield stroke: the front shield drawn back 0.3 m on the telescopic joint and pushed out again, gripper shoes clamped out during the stroke and released for the re-set; links, cutter | as all | unarmed |
| Titan (main-beam gripper) | cutterhead turns, rock-bolt drill rods withdraw and run in, cabin exhaust | 6: gripper cycle: the shoes stay clamped while the beam slides forward through them (they fall 0.6 m aft), then draw in off the wall and re-set forward; muck riding the conveyor aft; links, cutter | as all | unarmed |
| Leviathan (mega shield on crawlers) | cutterhead turns, roof beacon lit, power-pack stack exhaust blown aft, ventilation fan turning in the duct mouth | 4: four crawler belts, cutterhead, muck buckets round the rim passing in profile, duct fan, exhaust | as all | unarmed |
| Phantom (porpoising borer) | head trims its pitch on the rams (10, 11.5, 10.75 deg), battery-blister and probe-spike lamps | 4: head lowered to drive (as `move`), links, cutter | as all | unarmed |
| Atlas (segmental lining shield) | cutterhead turns, rail lamps front and back lit, hopper power-pack vent | 4: the finished lining rings slide aft past the machine one ring per cycle as the thrust rams shove it on, lining segments travel forward along the feed rail to the erector (a new one set on at the back), links, cutter | as all | unarmed |

## Known limits

- The idle cutter turns a third of a spoke per frame at 4 frames a second; for the three- and four-spoke heads
  (Wraith, Striker, Badger) that is faster than a real cutterhead at rest.
- Parts that exist only while working (exhaust puffs, Leviathan duct-fan blades and rim buckets, Watchdog magazine,
  Atlas rail lamps) are absent from the approved `idle` frame, so they appear from the second idle frame on.
- Weapons are small at game scale (Badger HMG ~12 px), so the flash reads best on side facings.
