# Gorer (`gorer`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier charger War-bug: car-sized rhino-beetle with a forward-curving horn of fused chitin; slow to start, then a fast straight-line charge that scatters infantry, flips light vehicles and gores whatever it hits.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_gorer_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/gorer/` |
| GIF previews | `docs/blight/gorer/preview/` |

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
| `idle` | idle | 4 | 4 | yes | 95x68 | 35,49 | idle loop |
| `trot` | move | 8 | 8 | yes | 96x68 | 35,49 | movement cycle |
| `gore` | attack | 6 | 10 | no | 118x76 | 49,51 | on the game's units/rifleman.png: gored and tossed |
| `toss` | attack | 6 | 10 | no | 121x79 | 52,53 | on the game's units/a_apc.png: rammed and flipped |
| `brace` | defense | 4 | 4 | yes | 100x64 | 39,43 | defensive stance |
| `charge` | signature | 8 | 14 | yes | 100x66 | 39,45 | the straight-line charge run; gore and toss play on contact |
| `death` | death | 6 | 8 | no | 107x72 | 45,49 | skids to a stop and splits open |

## Mechanisms modelled

GORER frame builder for the handoff (derived from the approved concept model blight_gorer.py). Rig params (blight_bugrig; three leg pairs) plus: head (head/horn pitch: + tosses up, - lowers the horn), split (0..1 death: the back splits open), far.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/gore_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 3.2 m in front: gored and tossed
- `preview/toss_kill.gif`: the game's own `assets/generated/units/a_apc.png + wrecks/a_apc_wreck.png (game source, g71 branch)` at 5.6 m in front: rammed and flipped

## Known limits

- `charge`: the straight-line charge run; gore and toss play on contact
- `death`: skids to a stop and splits open

## Build

```
python3 tools/art/blight/blight_handoff.py frames gorer
python3 tools/art/blight/blight_handoff.py render gorer
python3 tools/art/blight/blight_handoff.py sheets gorer
python3 tools/art/blight/blight_handoff.py previews gorer
python3 tools/art/blight/blight_handoff.py doc gorer
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
