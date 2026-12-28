# Maelstrom (`maelstrom`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Titan: a towering whirlwind of tentacles around a huge core; sweeps up whole squads, lifts tanks into the air and tears buildings apart. Frenzy: spins into a storm that flattens everything around it.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_maelstrom_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/maelstrom/` |
| GIF previews | `docs/blight/maelstrom/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 294x224 | 106,164 | idle loop |
| `surge` | move | 8 | 6 | yes | 303x226 | 111,166 | movement cycle |
| `sweep` | attack | 6 | 8 | no | 308x228 | 117,169 | on the game's units/rifleman.png: swept up |
| `lift` | attack | 8 | 6 | no | 343x245 | 137,169 | on the game's units/mbt.png: lifted into the air and crushed in the grip |
| `tear` | attack | 6 | 6 | no | 326x236 | 138,169 | on the game's buildings/b_bunker_built.png: torn apart |
| `coil` | defense | 4 | 4 | yes | 284x215 | 106,156 | defensive stance |
| `frenzy` | signature | 8 | 10 | yes | 301x227 | 109,166 | signature ability |
| `death` | death | 6 | 6 | no | 282x219 | 102,160 | dies |

## Mechanisms modelled

MAELSTROM frame builder (handoff), from the approved concept blight_maelstrom.py (Lasher Titan: a towering whirlwind of tentacles round a huge core). Params: c (core centre), phase (writhe), swirl (whirl rotation, rad), walk (None | gait phase of the ground tentacles), reach [((x, y, z), hook)] tentacles thrown to points, lift (None | (x, y, z) a tentacle coiled round a lifted load), splay (0..1 dead), glow, fx, fxseed, far, high.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/sweep_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 8.6 m in front: swept up
- `preview/lift_kill.gif`: the game's own `assets/generated/units/mbt.png + wrecks/mbt_wreck.png` at 9.0 m in front: lifted into the air and crushed in the grip
- `preview/tear_kill.gif`: the game's own `assets/generated/buildings/b_bunker_built.png + wrecks/rubble_2.png (game source, g71 branch)` at 13.0 m in front: torn apart

## Known limits

- None known.

## Build

```
python3 tools/art/blight/blight_handoff.py frames maelstrom
python3 tools/art/blight/blight_handoff.py render maelstrom
python3 tools/art/blight/blight_handoff.py sheets maelstrom
python3 tools/art/blight/blight_handoff.py previews maelstrom
python3 tools/art/blight/blight_handoff.py doc maelstrom
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
