# Quiller (`quiller`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Weak-tier ranged anti-infantry War-bug: a squat bug with a fan of hollow spines on its back; plants its legs to fire volleys of barbed spines that pin soldiers and carry spores; fires one last wild volley when it dies.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_quiller_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/quiller/` |
| GIF previews | `docs/blight/quiller/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 46x34 | 19,24 | idle loop |
| `trundle` | move | 8 | 8 | yes | 46x34 | 19,24 | movement cycle |
| `volley` | attack | 8 | 10 | no | 110x62 | 52,36 | on the game's units/rifleman.png: pinned by spines |
| `curl` | defense | 4 | 5 | yes | 46x33 | 20,22 | defensive stance |
| `pin_down` | signature | 8 | 10 | no | 108x59 | 54,31 | on the game's units/rifleman.png: suppressed in cover; suppresses: spines rain around the target in cover; frames 2-7 loop while suppressing |
| `death` | death | 6 | 8 | no | 59x39 | 27,24 | dies |

## Mechanisms modelled

QUILLER frame builder for the handoff (derived from the approved concept model blight_quiller.py). Rig params (blight_bugrig; three leg pairs) plus: fan (spine fan raise, rad), spent (share of spines fired: gaps in the fan), volley [(x, y, z, dx, dy, dz)] spines in flight, stuck [(x, y, z, dx, dy, dz)] spines stuck in the ground, flip (0..1 rolls onto its back, dead), far.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/volley_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 3.7 m in front: pinned by spines

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/pin_down_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 4.6 m in front: suppressed in cover

## Known limits

- `pin_down`: suppresses: spines rain around the target in cover; frames 2-7 loop while suppressing

## Build

```
python3 tools/art/blight/blight_handoff.py frames quiller
python3 tools/art/blight/blight_handoff.py render quiller
python3 tools/art/blight/blight_handoff.py sheets quiller
python3 tools/art/blight/blight_handoff.py previews quiller
python3 tools/art/blight/blight_handoff.py doc quiller
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
