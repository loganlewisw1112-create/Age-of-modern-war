# Weaver (`weaver`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier web-layer War-bug: a giant black spider-bug with molten veins, spinning sticky fungal webs; webs whole squads and cocoons them for the Nests. Web Field: covers an area in webs that trap infantry and light vehicles.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_weaver_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/weaver/` |
| GIF previews | `docs/blight/weaver/preview/` |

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
| `idle` | idle | 4 | 4 | yes | 188x116 | 85,73 | idle loop |
| `stalk` | move | 8 | 6 | yes | 196x118 | 86,73 | movement cycle |
| `web` | attack | 8 | 8 | no | 188x120 | 85,77 | on the game's units/rifleman.png: webbed and cocooned; the cocoon (frames 4-7) is the wrapped soldier, reeled in for the Nests |
| `rear` | defense | 4 | 4 | yes | 189x131 | 85,88 | defensive stance |
| `web_field` | signature | 8 | 8 | no | 188x116 | 85,73 | on the game's units/rifleman.png: stuck in the web field; the web left on the ground is the field's area; keep it as a ground decal while the field lasts |
| `death` | death | 6 | 6 | no | 188x115 | 85,72 | dies |

## Mechanisms modelled

WEAVER frame builder for the handoff (derived from the approved concept model blight_weaver.py). Rig params (blight_bugrig; four leg pairs) plus: tilt (abdomen raise, rad: aims the spinneret), front (0..1 front leg pair raised in a threat display), lines [((x, y, z), sag)] web lines shot from the spinneret to points, cocoons [(x, y, z, yaw, pitch)], field (x, y, r) a web field spreading on the ground, webs (bool: the web strung between its legs), dead (0..1 collapse into its own web).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/web_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 5.2 m in front: webbed and cocooned

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/web_field_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 5.0 m in front: stuck in the web field

## Known limits

- `web`: the cocoon (frames 4-7) is the wrapped soldier, reeled in for the Nests
- `web_field`: the web left on the ground is the field's area; keep it as a ground decal while the field lasts

## Build

```
python3 tools/art/blight/blight_handoff.py frames weaver
python3 tools/art/blight/blight_handoff.py render weaver
python3 tools/art/blight/blight_handoff.py sheets weaver
python3 tools/art/blight/blight_handoff.py previews weaver
python3 tools/art/blight/blight_handoff.py doc weaver
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
