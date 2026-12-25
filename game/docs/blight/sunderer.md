# Sunderer (`sunderer`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier anti-vehicle War-bug: a stag beetle with huge serrated saw mandibles, black chitin and molten veins; clamps a vehicle and saws it in half, crew included. Shear: cuts through a wall or gate.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_sunderer_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/sunderer/` |
| GIF previews | `docs/blight/sunderer/preview/` |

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
| `idle` | idle | 4 | 4 | yes | 97x58 | 43,35 | idle loop |
| `crawl` | move | 8 | 6 | yes | 98x59 | 44,36 | movement cycle |
| `saw` | attack | 8 | 8 | no | 115x67 | 55,39 | on the game's units/a_apc.png: sawn in half, crew included; frames 2-5 loop while sawing |
| `hunker` | defense | 4 | 4 | yes | 91x54 | 43,32 | defensive stance |
| `shear` | signature | 8 | 8 | no | 116x67 | 55,39 | on the game's buildings/b_bunker_built.png: cut through (the game's bunker stands in for a wall or gate); frames 2-5 loop while cutting; the structure gives at frame 6 |
| `death` | death | 6 | 6 | no | 99x61 | 43,38 | dies |

## Mechanisms modelled

SUNDERER frame builder for the handoff (derived from the approved concept model blight_sunderer.py). Rig params (blight_bugrig; three leg pairs) plus: gap (saw-mandible gap: 0.75 open .. 0.05 shut), saw (+-1 the mandibles grind sideways), lift (head raise, rad).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/saw_kill.gif`: the game's own `assets/generated/units/a_apc.png + wrecks/a_apc_wreck.png (game source, g71 branch)` at 6.6 m in front: sawn in half, crew included
- `preview/shear_kill.gif`: the game's own `assets/generated/buildings/b_bunker_built.png + wrecks/rubble_2.png (game source, g71 branch)` at 8.0 m in front: cut through (the game's bunker stands in for a wall or gate)

## Known limits

- `saw`: frames 2-5 loop while sawing
- `shear`: frames 2-5 loop while cutting; the structure gives at frame 6

## Build

```
python3 tools/art/blight/blight_handoff.py frames sunderer
python3 tools/art/blight/blight_handoff.py render sunderer
python3 tools/art/blight/blight_handoff.py sheets sunderer
python3 tools/art/blight/blight_handoff.py previews sunderer
python3 tools/art/blight/blight_handoff.py doc sunderer
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
