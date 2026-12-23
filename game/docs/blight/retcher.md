# Retcher (`retcher`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Weak-tier ranged War-bug: a squat bloated bug with a split jaw and an acid crop bulging in its throat; vomits acid in an arc that strips the skin off infantry; its crop ruptures in an acid splash when it dies.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_retcher_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/retcher/` |
| GIF previews | `docs/blight/retcher/preview/` |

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
| `idle` | idle | 4 | 6 | yes | 39x28 | 17,19 | idle loop |
| `skitter` | move | 8 | 12 | yes | 40x29 | 18,19 | movement cycle |
| `spit` | attack | 8 | 10 | no | 99x49 | 50,24 | on the game's units/rifleman.png: acid strips the skin |
| `hunker` | defense | 4 | 6 | yes | 38x26 | 18,17 | defensive stance |
| `spew` | signature | 8 | 10 | no | 112x58 | 56,29 | on the game's units/rifleman.png: caught in the fan of acid |
| `death` | death | 6 | 10 | no | 56x39 | 24,26 | dies |

## Mechanisms modelled

RETCHER frame builder for the handoff (derived from the approved concept model blight_retcher.py). Rig params (blight_bugrig) plus: gape (jaw), crop (acid-crop swell; 0 = ruptured), arcs [(y_end, progress)] acid streams from the jaw to the ground at x 3.2, far (x extent).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/spit_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 3.2 m in front: acid strips the skin
- `preview/spew_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 3.3 m in front: caught in the fan of acid

## Known limits

- None known.

## Build

```
python3 tools/art/blight/blight_handoff.py frames retcher
python3 tools/art/blight/blight_handoff.py render retcher
python3 tools/art/blight/blight_handoff.py sheets retcher
python3 tools/art/blight/blight_handoff.py previews retcher
python3 tools/art/blight/blight_handoff.py doc retcher
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
