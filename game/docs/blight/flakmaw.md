# Flakmaw (`flakmaw`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier anti-air War-bug: horse-sized, a wide throat on its back pointing at the sky like a gun mouth, ringed by fungal gills; spits bursts of hardened spore-shrapnel that shred aircraft and drones; useless against ground units.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_flakmaw_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/flakmaw/` |
| GIF previews | `docs/blight/flakmaw/preview/` |

## Format

- True scale 10 px per metre in the game's projection (8 px per metre along x and y, 9.8 px per metre of height); the
  game's 1.8 m rifleman is 18 px. 8 facings, row r = `V7.row_yaw(r)`; frames are columns.
- Each set's cell is cropped to the union of its own frames (sizes and pivots in the manifest; the pivot is the ground
  point under the unit, lifted for flyers and Titans).
- `@2x` sheets are rendered from the model at twice the size, not enlarged. Team masks per set (`_mask.png`,
  `_mask@2x.png`): the control glow (the Blight's signature), grown 1 px (2 px at @2x).
- The cast shadow is computed from the model along the game's sun direction and baked in at the game's shadow alpha (107),
  like the game's own sprites. Effects (blood, spray, chunks, dust, debris, spores) are drawn in the cell.
- The sheets carry no victims, so they are game-ready; victims appear only in the preview GIFs.

## Sets

| Set | Kind | Frames | fps | Loop | Cell (1x) | Pivot | What happens |
|---|---|---|---|---|---|---|---|
| `idle` | idle | 4 | 5 | yes | 59x44 | 21,32 | idle loop |
| `walk` | move | 8 | 9 | yes | 62x45 | 24,32 | movement cycle |
| `flak` | attack | 8 | 10 | no | 117x95 | 35,75 | on the game's units/a_uav.png (game source, g71 branch): shot down: hit by the first burst, blown apart by the second; air targets only; the bursts sit about 5 m up |
| `hunker` | defense | 4 | 5 | yes | 53x40 | 21,29 | defensive stance |
| `flak_screen` | signature | 8 | 10 | no | 120x100 | 36,78 | loops while the screen is up |
| `death` | death | 6 | 8 | no | 58x44 | 21,32 | dies |

## Mechanisms modelled

FLAKMAW frame builder for the handoff (derived from the approved concept model blight_flakmaw.py). Rig params (blight_bugrig; three leg pairs) plus: aim (lx, ly) the sky-throat leans toward, flare (gill ring flare), collapse (0..1 death: the throat folds over), shots [(x, y, z, r)] spore-shrapnel bursts in the air, trail (x, y, z) the line of spore shrapnel leaving the throat toward a point, high.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/flak_kill.gif`: the game's own `assets/generated/units/a_uav.png (game source, g71 branch)` at 1.7 m in front: shot down: hit by the first burst, blown apart by the second

## Known limits

- `flak`: air targets only; the bursts sit about 5 m up
- `flak_screen`: loops while the screen is up

## Build

```
python3 tools/art/blight/blight_handoff.py frames flakmaw
python3 tools/art/blight/blight_handoff.py render flakmaw
python3 tools/art/blight/blight_handoff.py sheets flakmaw
python3 tools/art/blight/blight_handoff.py previews flakmaw
python3 tools/art/blight/blight_handoff.py doc flakmaw
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
