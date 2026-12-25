# Thresher (`thresher`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier Lasher whose tentacles carry bone blades; sweeps through a squad and cuts it down. Spin: whirls its bladed tentacles into a spinning disc that shreds everything around it.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_thresher_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/thresher/` |
| GIF previews | `docs/blight/thresher/preview/` |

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
| `idle` | idle | 4 | 6 | yes | 62x41 | 25,27 | idle loop |
| `skitter` | move | 8 | 12 | yes | 62x43 | 25,29 | movement cycle |
| `sweep` | attack | 6 | 12 | no | 81x51 | 35,32 | on the game's units/rifleman.png: cut down by the blades |
| `coil` | defense | 4 | 6 | yes | 59x39 | 25,25 | defensive stance |
| `spin` | signature | 8 | 16 | yes | 59x41 | 25,27 | on the game's units/rifleman.png: caught in the spin |
| `death` | death | 6 | 10 | no | 61x41 | 25,27 | dies |

## Mechanisms modelled

THRESHER frame builder (handoff), from the approved concept blight_thresher.py: a core with ten bladed tentacles. Params: c (core centre), spin (0..1 blades swept flat into a spinning disc), turn (disc rotation, rad), phase, walk, splay, glow, fx.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/sweep_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.3 m in front: cut down by the blades
- `preview/spin_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.0 m in front: caught in the spin

## Known limits

- None known.

## Build

```
python3 tools/art/blight/blight_handoff.py frames thresher
python3 tools/art/blight/blight_handoff.py render thresher
python3 tools/art/blight/blight_handoff.py sheets thresher
python3 tools/art/blight/blight_handoff.py previews thresher
python3 tools/art/blight/blight_handoff.py doc thresher
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
