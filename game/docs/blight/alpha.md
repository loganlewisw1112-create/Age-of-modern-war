# Alpha (`alpha`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier Lasher leader: a big core in a knot of hooked tentacles; impales soldiers and hoists them. Pack Hunt: rears and lifts its hooks to call the Lashers around it into a coordinated hunt.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_alpha_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/alpha/` |
| GIF previews | `docs/blight/alpha/preview/` |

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
| `idle` | idle | 4 | 6 | yes | 99x70 | 36,49 | idle loop |
| `stalk` | move | 8 | 10 | yes | 98x70 | 36,49 | movement cycle |
| `impale` | attack | 6 | 10 | no | 106x73 | 45,50 | on the game's units/rifleman.png: impaled and hoisted |
| `coil` | defense | 4 | 6 | yes | 88x65 | 36,45 | defensive stance |
| `pack_hunt` | signature | 6 | 6 | no | 108x78 | 40,56 | the signal: nearby Lashers switch to coordinated hunting |
| `death` | death | 6 | 8 | no | 90x69 | 36,49 | dies |

## Mechanisms modelled

ALPHA frame builder (handoff), from the approved concept blight_alpha.py via blight_lasherrig (bigger, hooked tentacles). Params: blight_lasherrig frame params; reach tentacles end in hooks.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/impale_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.5 m in front: impaled and hoisted

## Known limits

- `pack_hunt`: the signal: nearby Lashers switch to coordinated hunting

## Build

```
python3 tools/art/blight/blight_handoff.py frames alpha
python3 tools/art/blight/blight_handoff.py render alpha
python3 tools/art/blight/blight_handoff.py sheets alpha
python3 tools/art/blight/blight_handoff.py previews alpha
python3 tools/art/blight/blight_handoff.py doc alpha
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
