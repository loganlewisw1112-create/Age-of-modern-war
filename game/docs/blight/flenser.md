# Flenser (`flenser`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier mantis War-bug with serrated raptorial arms and a human ribcage fused into its thorax; stalks slowly, strikes too fast to see, grabs a soldier and flays him. Ambush Stance: crouched, arms cocked.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_flenser_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/flenser/` |
| GIF previews | `docs/blight/flenser/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 49x37 | 19,27 | idle loop |
| `stalk` | move | 8 | 7 | yes | 50x38 | 19,28 | movement cycle |
| `strike` | attack | 6 | 12 | no | 75x50 | 30,34 | on the game's units/rifleman.png: hooked, lifted and flayed |
| `guard` | defense | 4 | 5 | yes | 49x40 | 19,30 | defensive stance |
| `ambush` | signature | 6 | 8 | no | 50x39 | 19,29 | frames 3-5 hold the stance; strike plays from it |
| `death` | death | 6 | 10 | no | 64x48 | 25,32 | dies |

## Mechanisms modelled

FLENSER frame builder for the handoff (derived from the approved concept model blight_flenser.py). Rig params (blight_bugrig; two leg pairs) plus: arms {s: key | (key1, key2, t)} raptorial-arm poses (rest, cocked, strike, grab, guard, dead), crouch (0..1 ambush stance, body lowered), gape (mandibles).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/strike_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.0 m in front: hooked, lifted and flayed

## Known limits

- `ambush`: frames 3-5 hold the stance; strike plays from it

## Build

```
python3 tools/art/blight/blight_handoff.py frames flenser
python3 tools/art/blight/blight_handoff.py render flenser
python3 tools/art/blight/blight_handoff.py sheets flenser
python3 tools/art/blight/blight_handoff.py previews flenser
python3 tools/art/blight/blight_handoff.py doc flenser
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
