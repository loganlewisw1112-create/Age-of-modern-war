# Broodwing (`broodwing`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier Flyer: a huge flying beetle with a belly cradle of chitin ribs; swoops to snap up soldiers. Air Drop: carries a pack of half-grown Gnashers in its cradle and drops them behind enemy lines.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_broodwing_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/broodwing/` |
| GIF previews | `docs/blight/broodwing/preview/` |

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
| `idle` | idle | 4 | 8 | yes | 190x149 | 62,113 | idle loop |
| `fly` | move | 8 | 10 | yes | 188x149 | 61,113 | movement cycle |
| `dive` | attack | 6 | 8 | no | 201x152 | 70,115 | on the game's units/rifleman.png: snapped up in a swoop |
| `shield` | defense | 4 | 6 | yes | 137x106 | 48,79 | defensive stance |
| `air_drop` | signature | 8 | 8 | no | 188x148 | 61,112 | the dropped Gnashers become real Gnasher units when they land (spawn at their positions) |
| `death` | death | 6 | 8 | no | 183x135 | 62,99 | dies |

## Mechanisms modelled

BROODWING frame builder (handoff), from the approved concept blight_broodwing.py: a huge flying beetle with a belly cradle of chitin ribs. Params: c (body centre), pitch, roll, flap (-1..1 wing stroke), open (0..1 wing cases raised), cradle (0..1 belly cradle opened to drop its load), young [(x, y, z, yaw, s)] half-grown Gnashers in or falling from the cradle, gape (mandibles), fx, fxseed, high, far.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/dive_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 4.8 m in front: snapped up in a swoop

## Known limits

- `air_drop`: the dropped Gnashers become real Gnasher units when they land (spawn at their positions)

## Build

```
python3 tools/art/blight/blight_handoff.py frames broodwing
python3 tools/art/blight/blight_handoff.py render broodwing
python3 tools/art/blight/blight_handoff.py sheets broodwing
python3 tools/art/blight/blight_handoff.py previews broodwing
python3 tools/art/blight/blight_handoff.py doc broodwing
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
