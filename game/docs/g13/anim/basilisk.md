# UA-03 Basilisk: full animated sheets (G13 slice 5, round 4 of 5)

Owner, 2026-12-08: "Approved, start Basilisk" (the Wyvern set was approved in the same message). Built the same way
as the Wyvern (`docs/g13/anim/wyvern.md`), following the animated-sheet answers recorded in
`docs/g13/AIR_WING_DESIGNS.md` ("Full animated sheets"). Art only: nothing is written under `assets/`, no unit
definition and no game code. The G13 slice build still waits for the owner.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g13_basilisk_anim.gd` |
| Sheet generator (cells, effects, merge, manifest) | `tools/art/g13_basilisk_sheet.gd` |
| Looping previews (uses the Gryphon preview's panels) | `tools/art/g13_basilisk_preview.py` |
| Sheets, @2x, shadow and team-mask sheets, effect sheets, manifest | `docs/g13/anim/basilisk/` |
| Previews (GIF, game speed) | `docs/g13/anim/basilisk/preview/` |

Build (from `game/`, about 13 minutes on 6 workers):

```
godot --headless --path . -s tools/art/g13_basilisk_sheet.gd -- --cells --sheets=hover,cruise,ramp,shot,gun,damage --rows=0-15 --hk=1 --tmp=<dir>
godot ... --cells ... --hk=2 --tmp=<dir>          (split --rows across workers)
godot ... --fx --tmp=<dir>
godot ... --merge --tmp=<dir>
python tools/art/g13_basilisk_preview.py docs/g13/anim/basilisk
```

## Format

Same as the other aircraft: true scale (10 px per metre, soldier 18 px), 16 facing rows (row r faces yaw r x 22.5
deg), a model-rendered `@2x` sheet and a `_shadow` sheet beside every sheet, `alt_m` per frame in the manifest,
effects laid over the outlined craft (`O.render_air`). Like the Wyvern it keeps its team patches (approved as
drawn), so each sheet also has a `_mask` and `@2x_mask` sheet, named as in G12; the previews tint them blue. The same
runtime work is still needed before any of it can be used in the game (16 facings in
`presentation/view/batch_art.gd`, a per-frame shadow, the ground-wash ring).

- The airframe is the approved Basilisk exactly as `A.basilisk`: a 9 m uncrewed interceptor after the XQ-58
  Valkyrie (chined body, dorsal intake, slit exhaust, V-tail), telescoping wings, two drop-down lift turbines fore
  and aft under belly doors, the catapult sled lug and a chin gun.
- Added for the animation, from real mechanisms:
  - **Side weapon bays.** One under each chine. The door swings up and out, and a trapeze swings the air-to-air missile
    out into the air stream before its motor lights and it leaves forward off the rail (F-22 side bays, LAU-141/A
    trapeze). The approved drawing had no visible weapon bay.
  - **Vectoring lift turbines.** Each turbine tilts sideways on its arms. Tilting both one way slides it; tilting
    front and rear opposite ways turns it on the spot.
- It has no crew, so there is no ejection and no pilot figure.
- Its targets are in the air, so both weapon effects are air bursts drawn at the target's point, with no ground
  scorch.

## Sheets (16 facing rows each; @2x, _shadow and _mask beside each)

| Sheet | Frames | Cell (1x) | Pivot |
|---|---|---|---|
| `basilisk_hover.png` | 14: idle_0..5, slide_l_0, slide_l_1, slide_r_0, slide_r_1, pivot_l_0, pivot_l_1, pivot_r_0, pivot_r_1 | 122 x 120 | 61, 89 |
| `basilisk_cruise.png` | 18: move_0..3, tocruise_0..5, dash_0, dash_1, bank_l, bank_r, break_l, break_r, dive, climb | 198 x 134 | 99, 98 |
| `basilisk_ramp.png` | 19: exit_0..2, pitch_0..2, extend_0..3, away_0, away_1, retract_0..2, sink_0..3 | 196 x 146 | 98, 93 |
| `basilisk_shot.png` | 8: shot_0..7 | 354 x 220 | 177, 131 |
| `basilisk_gun.png` | 4: gun_0..3 | 516 x 262 | 258, 175 |
| `basilisk_damage.png` | 14: dmg1_0, dmg1_1, dmg2_0, dmg2_1, dmg3_0, dmg3_1, crash_0..7 | 244 x 182 | 122, 140 |

77 frames in all. Previews (`preview/`, 16 GIFs at game speed, facings 3 and 10): idle, slide, pivot_on_the_spot,
cruise_and_banks, hover_to_cruise_and_back, dash_break_dive_climb, launch_from_ramp_tube, home_into_ramp_tube,
missile_shot_and_air_burst, gun_burst_and_hits, damage_stages, crash, turn_16_facings, fx_aam, fx_guns,
fx_ground_wash_by_terrain.

## Sequences: what moves, and the real mechanism

| Sequence | Frames | What moves | Modelled on |
|---|---|---|---|
| idle | 6, loop | hovers on the two drop-down lift turbines (hot jets straight down) with the main engine idling; slight bob | owner Q7: both jets hover to save power |
| slide_l, slide_r | 2 + 2, loop | both turbines tilt to blow the other way; the body leans 5 deg into the slide | vectored lift |
| pivot_l, pivot_r | 2 + 2, loop | front turbine tilted one way and rear the other, so it turns on the spot (the runtime steps the facing) | differential vectoring |
| move | 4, loop | jet-borne cruise: turbines folded in, belly doors shut, flat hot plume from the slit exhaust | XQ-58 |
| to_cruise | 6 | the main engine runs up while the turbines fold up into the belly and the doors shut. Reversed = back to hover | lift-jet conversion |
| dash | 2, loop | full power, longer brighter plume, to an intercept | |
| bank_l, bank_r | 1 + 1 | wide fast-jet bank, 35 deg | owner Q1: fast jets bank in wide arcs |
| break_l, break_r | 1 + 1 | hard break, 70 deg, at full power | owner 8A: head-on shot, then break off |
| dive, climb | 1 + 1 | nose down onto a target below; nose up and away after the pass | owner 8C: dive, fire, climb away |
| launch | 12 | the sled catapult throws it out of its 60 deg ramp tube with the wings in and the engine at full power; it pitches over, slides its wings out (fold D) and flies away. The runtime moves it along the launch line; the sled stays in the tube | owner: sled catapult up its own angled ramp tube; XQ-58 rail launch |
| home | 7 | over its portal on the lift turbines it slides its wings in, then glides nose-down into the ramp tube (the runtime moves it down the tube line) | owner Q4: glides down its angled ramp tube on its lift turbines |
| shot | 8 | head-on missile shot: both side bay doors open, the trapezes swing the missiles out, the motors light, they leave forward off the rails, the trapezes and doors close | F-22 side bays |
| gun | 4 | chin gun burst with muzzle flash, tracers and gun smoke (loop frames 0-2 while firing) | owner 8B: gun and missiles behind slow targets |
| dmg1, dmg2, dmg3 | 2 each, loop | 1: grey smoke from the engine bay; 2: black smoke, sparks, soot; 3: fire at the right wing root | |
| crash | 8 | a hit shears the right outer wing panel; it rolls into a spiral and hits; it burns to a blackened wreck with the panel lying beside it | |

## Effects

| Effect | Frames | What it shows |
|---|---|---|
| `fx_aam` | 12, once | the missile's proximity fuze bursting beside its target: flash, a shell of fragments racing out, fireball, a black smoke puff hanging in the air, debris falling. Pivot = the target's point in the air |
| `fx_guns` | 4, loop | 20 mm rounds striking an air target: hit flashes, sparks, small grey puffs. Pivot = the target's point in the air |
| `fx_wash` | 8, loop, 4 rows | the ground ring under it when it hovers low, one row per terrain: dust, water, snow, leaves. Drawn at the craft's ground point, fading out by 8 m of height (ring from 3 to 11 m out) |

## Known limits

- Its ramp tube's portal and the catapult sled belong to the tube's own art (the tube contact sheets come after the
  five aircraft). The launch frames start with the tail at the rim.
- In the launch climb-out, the rows that face the camera show its belly, because the nose points up at the viewer.
- The damage stages use the cruise pose.
