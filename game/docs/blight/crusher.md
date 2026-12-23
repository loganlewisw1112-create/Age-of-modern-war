# Crusher (`crusher`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier heavy assault War-bug, bigger than a tank: a massive low black-chitin beetle with molten veins and a battering-ram head; walks through walls, rams buildings and tanks, crushes vehicles under its forelegs. Breach.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_crusher_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/crusher/` |
| GIF previews | `docs/blight/crusher/preview/` |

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
| `idle` | idle | 4 | 4 | yes | 121x79 | 50,53 | idle loop |
| `march` | move | 8 | 6 | yes | 126x81 | 54,53 | movement cycle |
| `ram` | attack | 8 | 8 | no | 174x93 | 85,52 | on the game's units/mbt.png: rammed |
| `stomp` | attack | 8 | 8 | no | 150x93 | 70,57 | on the game's units/mbt.png: crushed under the forelegs |
| `brace` | defense | 4 | 4 | yes | 122x79 | 52,52 | very heavy front armour; the glowing side vents stay exposed |
| `breach` | signature | 8 | 8 | no | 197x106 | 94,60 | on the game's buildings/b_bunker_built.png: smashed through (the game's bunker stands in for walls, gates and bunker doors) |
| `death` | death | 6 | 6 | no | 120x77 | 50,51 | the shell stays on the field as cover |

## Mechanisms modelled

CRUSHER frame builder for the handoff (derived from the approved concept model blight_crusher.py). Rig params (blight_bugrig; three huge leg pairs) plus: ram (head drive forward, m), head (head pitch), fore (None | (x, y_abs, z) the front leg pair raised or stamping down on a point), far.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/ram_kill.gif`: the game's own `assets/generated/units/mbt.png + wrecks/mbt_wreck.png` at 8.6 m in front: rammed
- `preview/stomp_kill.gif`: the game's own `assets/generated/units/mbt.png + wrecks/mbt_wreck.png` at 7.6 m in front: crushed under the forelegs
- `preview/breach_kill.gif`: the game's own `assets/generated/buildings/b_bunker_built.png + wrecks/rubble_2.png (game source, g71 branch)` at 9.4 m in front: smashed through (the game's bunker stands in for walls, gates and bunker doors)

## Known limits

- `brace`: very heavy front armour; the glowing side vents stay exposed
- `death`: the shell stays on the field as cover

## Build

```
python3 tools/art/blight/blight_handoff.py frames crusher
python3 tools/art/blight/blight_handoff.py render crusher
python3 tools/art/blight/blight_handoff.py sheets crusher
python3 tools/art/blight/blight_handoff.py previews crusher
python3 tools/art/blight/blight_handoff.py doc crusher
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
