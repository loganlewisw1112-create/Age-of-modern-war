# Delver (`delver`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier tunneler War-bug: car-sized armoured digging bug with shovel forelimbs; digs fast underground, slow on the surface. Tunnel Raid: carries a squad underground and bursts up through bunker floors and walls.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_delver_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/delver/` |
| GIF previews | `docs/blight/delver/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 69x46 | 33,28 | idle loop |
| `crawl` | move | 8 | 7 | yes | 69x47 | 33,29 | movement cycle |
| `tunnel` | move | 8 | 10 | yes | 69x38 | 33,21 | travelling underground: only the heaving mound shows (mask-exempt set) |
| `dig` | attack | 6 | 10 | no | 93x58 | 42,37 | on the game's units/rifleman.png: hacked down |
| `burrow` | defense | 4 | 6 | no | 81x46 | 38,27 | goes underground (then plays tunnel) |
| `tunnel_raid` | signature | 8 | 10 | no | 97x61 | 44,40 | on the game's units/rifleman.png: the defender inside; bursts up through a floor slab; the squad it carries follows it out |
| `death` | death | 6 | 8 | no | 85x57 | 35,37 | dies |

## Mechanisms modelled

DELVER frame builder for the handoff (derived from the approved concept model blight_delver.py). Rig params (blight_bugrig; two walking leg pairs) plus: shovels {s: key | (key1, key2, t)} forelimb poses (rest, dig, raise, swipe), buried (0..1 sinks into the ground, nose first), mound (0..1 heaped dirt over a tunnel), slab (0..1 a floor slab bursting apart around it), far.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/dig_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.8 m in front: hacked down
- `preview/tunnel_raid_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 3.0 m in front: the defender inside

## Known limits

- `tunnel`: travelling underground: only the heaving mound shows (mask-exempt set)
- `burrow`: goes underground (then plays tunnel)
- `tunnel_raid`: bursts up through a floor slab; the squad it carries follows it out

## Build

```
python3 tools/art/blight/blight_handoff.py frames delver
python3 tools/art/blight/blight_handoff.py render delver
python3 tools/art/blight/blight_handoff.py sheets delver
python3 tools/art/blight/blight_handoff.py previews delver
python3 tools/art/blight/blight_handoff.py doc delver
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
