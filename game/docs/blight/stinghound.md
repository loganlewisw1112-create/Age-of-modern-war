# Stinghound (`stinghound`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Weak-tier pack War-bug: a lean wasp-waisted hunter that runs in packs, flares its stub wings to charge, and stings; the spores make victims stagger and begin to turn.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_stinghound_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/stinghound/` |
| GIF previews | `docs/blight/stinghound/preview/` |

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
| `idle` | idle | 4 | 6 | yes | 41x29 | 18,19 | idle loop |
| `run` | move | 8 | 14 | yes | 45x31 | 21,20 | movement cycle |
| `sting` | attack | 6 | 12 | no | 61x38 | 26,24 | on the game's units/rifleman.png: stung and infected |
| `rear` | defense | 4 | 6 | yes | 43x32 | 19,21 | defensive stance |
| `leap` | signature | 8 | 12 | no | 97x56 | 44,34 | on the game's units/rifleman.png: bowled over and stung; Pack Sting: the charge-leap the pack opens with |
| `death` | death | 6 | 10 | no | 61x44 | 24,31 | dies |

## Mechanisms modelled

STINGHOUND frame builder for the handoff (derived from the approved concept model blight_stinghound.py). Rig params (blight_bugrig) plus: flare (0..1 stub wings), curl (0..1 abdomen curls under to thrust the stinger), gape (mandibles), tuck (0..1 legs drawn in mid-leap).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/sting_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 1.85 m in front: stung and infected
- `preview/leap_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 3.3 m in front: bowled over and stung

## Known limits

- `leap`: Pack Sting: the charge-leap the pack opens with

## Build

```
python3 tools/art/blight/blight_handoff.py frames stinghound
python3 tools/art/blight/blight_handoff.py render stinghound
python3 tools/art/blight/blight_handoff.py sheets stinghound
python3 tools/art/blight/blight_handoff.py previews stinghound
python3 tools/art/blight/blight_handoff.py doc stinghound
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
