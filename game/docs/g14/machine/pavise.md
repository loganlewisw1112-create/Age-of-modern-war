# Pavise: full animated sheets (G14 Machine unit)

Art only: nothing under `assets/`, no unit definition, no game code. Look approved at the pilot gate (Harrower,
Drillfang); weapon edges (shield rim and point, plant spike, toe claws, heel spurs, balancing-hand claw, tail spike)
are tapered to real points with a bright steel highlight.

## Design
About 2.4 m long escort: light digitigrade two-legged runner, small hunched body, one heavy shield arm carrying a
3.15 m pavise (pointed plant spike, sharp rim, vision slot with the orange sensor behind it, team banner), a small
balancing arm with a two-finger claw, a short counterweight tail ending in a spike. Same faction look as Gorilla
Brute / Vault Spider (gunmetal plates, cyan/amber accents, rams, HD bolt detail on @2x).

## Files
| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_pavise_anim.gd` |
| Sheet generator (cells, merge, manifest, contact) | `tools/art/g14_mach_pavise_sheet.gd` |
| GIF previews (Pillow) | `tools/art/g14_mach_pavise_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact | `docs/g14/machine/pavise/` |
| Previews | `docs/g14/machine/pavise/preview/` |

Build (from `game/`, one Godot process at a time):
```
godot --headless --path . -s tools/art/g14_mach_pavise_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_pavise_preview.py docs/g14/machine/pavise
```

## Sets (8 facing rows, row r = V7.row_yaw(r); each cell cropped to the union of that set's frames)
| Set | Kind | Frames | fps | What happens |
|---|---|---|---|---|
| idle | idle | 4 | 6 | shield planted at its side, breathing, sensor pulse |
| move | move | 8 | 12 | quick biped run, shield carried forward and tilted, balancing arm and tail counter-swing |
| raise | defense | 4 | 8 | shield swings forward, spike plants with dust, unit crouches behind it |
| block | signature | 6 | 10 | tracers hit the shield, it flares at each hit, sparks ricochet, the unit rocks and holds |
| shove | attack | 6 | 12 | wind-up, lunge, hard shield thrust into a generic stand-in post (dents, tilts, dust) |
| death | death | 6 | 8 | shield wrenched away and falls, legs buckle, fire and smoke, wreck |

## Previews
Panels are 2.4 m units, so they are enlarged x3 (nearest-neighbour) on top of the @2x sheets (zoom x6 printed in each
label). The soldier scale figure stands in its own strip at the left, clear of the unit and targets.

## Fix pass (2026-12-10)
- block: body pitch rocks back ~10 degrees and slides ~0.5 m on each hit (frames 1, 3, 4), shield tilts back with it, then pushes forward past rest on frames 2 and 5.
- death frame 0: the hit flare glow no longer covers the shield banner and the banner is drawn after the flares, so every facing keeps team-mask pixels (6-31 px per facing, was 0-4 on several).
- contact sheet: every sprite is placed by its manifest pivot on one shared baseline per row, with the Brute and Spider.
