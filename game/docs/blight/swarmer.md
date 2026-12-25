# Swarmer (`swarmer`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Weak-tier Flyer: a fast winged bug that comes in clouds; dives onto soldiers and bites. Latch: clings to a soldier (or a drone) and eats into it.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_swarmer_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/swarmer/` |
| GIF previews | `docs/blight/swarmer/preview/` |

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
| `idle` | idle | 4 | 12 | yes | 60x55 | 15,45 | idle loop |
| `fly` | move | 8 | 14 | yes | 60x54 | 15,44 | movement cycle |
| `dive` | attack | 6 | 12 | no | 78x61 | 33,44 | on the game's units/rifleman.png: bitten |
| `evade` | defense | 4 | 12 | yes | 68x63 | 16,51 | defensive stance |
| `latch` | signature | 6 | 8 | no | 75x47 | 33,30 | on the game's units/rifleman.png: eaten into; it rides its victim down; on a drone it clings the same way |
| `death` | death | 6 | 10 | no | 65x53 | 21,42 | dies |

## Mechanisms modelled

SWARMER frame builder (handoff), from the approved concept blight_swarmer.py (one bug of the swarm). Params: c (body centre), pitch, flap (-1..1 wing stroke), legs_out (0..1 legs reach forward to grip), dead (bool: burst on the ground), fx, fxseed.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/latch_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 1.8 m in front: eaten into

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/dive_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 1.8 m in front: bitten

## Known limits

- `latch`: it rides its victim down; on a drone it clings the same way

## Build

```
python3 tools/art/blight/blight_handoff.py frames swarmer
python3 tools/art/blight/blight_handoff.py render swarmer
python3 tools/art/blight/blight_handoff.py sheets swarmer
python3 tools/art/blight/blight_handoff.py previews swarmer
python3 tools/art/blight/blight_handoff.py doc swarmer
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
