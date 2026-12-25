# Hush (`hush`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier Lasher ambusher: a quiet knot that strikes from stillness. Play Dead: winds its tentacles round its core into a dead-looking ball, its glow gone dim, and waits for someone to come close.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_hush_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/hush/` |
| GIF previews | `docs/blight/hush/preview/` |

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
| `idle` | idle | 4 | 6 | yes | 52x37 | 20,26 | idle loop |
| `creep` | move | 8 | 10 | yes | 52x37 | 20,26 | movement cycle |
| `strike` | attack | 6 | 12 | no | 72x45 | 32,29 | on the game's units/rifleman.png: struck from stillness |
| `coil` | defense | 4 | 6 | yes | 47x35 | 19,24 | defensive stance |
| `play_dead` | signature | 6 | 6 | no | 49x38 | 19,27 | hold the last frame while playing dead; strike plays straight out of it |
| `death` | death | 6 | 10 | no | 51x39 | 20,28 | dies |

## Mechanisms modelled

HUSH frame builder (handoff), from the approved concept blight_hush.py: a quiet core that can coil up and play dead. Params: blight_lasherrig frame params plus coiled (0..1 tentacles wound round the core into a dead-looking ball).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/strike_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 1.65 m in front: struck from stillness

## Known limits

- `play_dead`: hold the last frame while playing dead; strike plays straight out of it

## Build

```
python3 tools/art/blight/blight_handoff.py frames hush
python3 tools/art/blight/blight_handoff.py render hush
python3 tools/art/blight/blight_handoff.py sheets hush
python3 tools/art/blight/blight_handoff.py previews hush
python3 tools/art/blight/blight_handoff.py doc hush
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
