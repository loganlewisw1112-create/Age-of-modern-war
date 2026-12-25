# Dragger (`dragger`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Weak-tier worker Fungal Horror: a fast-oozing slime-mould mass of root-tendrils that builds Nests and hauls bodies, carcasses, logs and the wounded back to them. A weak tendril lash; avoids fights.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_dragger_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/dragger/` |
| GIF previews | `docs/blight/dragger/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 70x38 | 34,20 | idle loop |
| `ooze` | move | 8 | 10 | yes | 82x44 | 40,23 | movement cycle |
| `lash` | attack | 6 | 10 | no | 73x46 | 36,27 | on the game's units/rifleman.png: knocked down, not killed |
| `spread` | defense | 4 | 5 | yes | 79x42 | 39,22 | flattens out and spreads thin to avoid a fight |
| `haul` | signature | 8 | 8 | yes | 71x39 | 35,21 | loops while dragging; the load (log, carcass) is part of the sprite, played while the Dragger moves backwards |
| `death` | death | 6 | 6 | no | 87x46 | 43,24 | dies |

## Mechanisms modelled

DRAGGER frame builder for the handoff (derived from the approved concept model blight_dragger.py). Frame params: zs (height scale, 1 = alive, 0.35 = dead stain), stretch (front-back elongation), shift (lump shift forward, m), dx (body), wave (tendril wave phase), reach (front tendrils extend, m), lash {i: (x, y, z)} tendrils raised to a point (i in 0..17), haul (True: drag a log and a carcass behind on coiled tendrils), load (x of the load), fade (0..1 colour drains to a dead stain), bubbles (bool), fx (blight_animfx effects).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/lash_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 2.2 m in front: knocked down, not killed

## Known limits

- `haul`: loops while dragging; the load (log, carcass) is part of the sprite, played while the Dragger moves backwards
- `spread`: flattens out and spreads thin to avoid a fight

## Build

```
python3 tools/art/blight/blight_handoff.py frames dragger
python3 tools/art/blight/blight_handoff.py render dragger
python3 tools/art/blight/blight_handoff.py sheets dragger
python3 tools/art/blight/blight_handoff.py previews dragger
python3 tools/art/blight/blight_handoff.py doc dragger
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
