# Cleaver (`cleaver`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Weak-tier main battle line War-bug: horse-sized, six legs with two huge scythe forelimbs and spore stalks along its spine; skitters fast, climbs walls and rubble; scythes cut soldiers in half and pry open light vehicles.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_cleaver_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/cleaver/` |
| GIF previews | `docs/blight/cleaver/preview/` |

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
| `idle` | idle | 4 | 6 | yes | 54x40 | 20,29 | idle loop |
| `skitter` | move | 8 | 14 | yes | 57x41 | 22,29 | movement cycle |
| `slash` | attack | 6 | 12 | no | 77x54 | 35,36 | on the game's units/rifleman.png: cut in half |
| `pry` | attack | 6 | 10 | no | 79x48 | 36,30 | on the game's units/a_apc.png: pried open |
| `guard` | defense | 4 | 6 | yes | 53x38 | 19,27 | defensive stance |
| `frenzy` | signature | 6 | 12 | yes | 71x53 | 31,37 | Endless: the Surge-wave melee loop (the bulk of every wave) |
| `death` | death | 6 | 10 | no | 64x47 | 27,32 | dies |

## Mechanisms modelled

CLEAVER frame builder for the handoff (derived from the approved concept model blight_cleaver.py). Rig params (blight_bugrig; two walking leg pairs) plus: scythes {s: key | (key1, key2, t)} forelimb poses (rest, raised, slash, hook, guard, dead), gape (mandibles).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/slash_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.25 m in front: cut in half

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/pry_hit.gif`: the game's own `assets/generated/units/a_apc.png + wrecks/a_apc_wreck.png (game source, g71 branch)` at 5.0 m in front: pried open

## Known limits

- `frenzy`: Endless: the Surge-wave melee loop (the bulk of every wave)

## Build

```
python3 tools/art/blight/blight_handoff.py frames cleaver
python3 tools/art/blight/blight_handoff.py render cleaver
python3 tools/art/blight/blight_handoff.py sheets cleaver
python3 tools/art/blight/blight_handoff.py previews cleaver
python3 tools/art/blight/blight_handoff.py doc cleaver
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
