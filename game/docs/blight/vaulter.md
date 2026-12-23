# Vaulter (`vaulter`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier Lasher on two thick spring-coiled hind tentacles: bounds across the field and drops onto a target, hooking it down. Vault: a long spring leap over walls and obstacles.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_vaulter_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/vaulter/` |
| GIF previews | `docs/blight/vaulter/preview/` |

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
| `idle` | idle | 4 | 6 | yes | 45x34 | 16,24 | idle loop |
| `bound` | move | 8 | 12 | yes | 48x38 | 16,28 | movement cycle |
| `drop` | attack | 6 | 12 | no | 74x47 | 34,29 | on the game's units/rifleman.png: dropped on and hooked down |
| `coil` | defense | 4 | 6 | yes | 41x30 | 15,20 | defensive stance |
| `vault` | signature | 8 | 12 | no | 107x72 | 48,48 | on the game's units/rifleman.png: landed on |
| `death` | death | 6 | 10 | no | 41x32 | 14,23 | dies |

## Mechanisms modelled

VAULTER frame builder (handoff), from the approved concept blight_vaulter.py: a light core on two coiled spring-tentacles. Params: c (core centre), coil (spring turns: compressed > 2.2 > stretched), sprung (0..1 springs stretched long, in the air), phase, legs (small leg tentacles), reach [(x, y, z)] hooked tentacles to points, splay, glow, fx.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/drop_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 1.9 m in front: dropped on and hooked down
- `preview/vault_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 3.3 m in front: landed on

## Known limits

- None known.

## Build

```
python3 tools/art/blight/blight_handoff.py frames vaulter
python3 tools/art/blight/blight_handoff.py render vaulter
python3 tools/art/blight/blight_handoff.py sheets vaulter
python3 tools/art/blight/blight_handoff.py previews vaulter
python3 tools/art/blight/blight_handoff.py doc vaulter
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
