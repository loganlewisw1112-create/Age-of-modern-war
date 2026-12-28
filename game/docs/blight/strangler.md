# Strangler (`strangler`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Weak-tier snare Fungal Horror: a fungal stalk on root legs crowned with sticky coiled cords. Fires cords at range, snares a soldier, reels him in and wraps him to infect him; Reel yanks soldiers out of cover.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_strangler_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/strangler/` |
| GIF previews | `docs/blight/strangler/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 54x44 | 18,34 | idle loop |
| `walk` | move | 8 | 8 | yes | 58x46 | 21,35 | movement cycle |
| `snare` | attack | 8 | 10 | no | 98x59 | 44,36 | on the game's units/rifleman.png: snared, reeled in and wrapped; the cocoon in frames 6-7 is the wrapped soldier (part of the sprite) |
| `recoil` | defense | 4 | 6 | yes | 54x43 | 18,33 | cords pulled in tight: played under fire (fire cuts its cords) |
| `reel` | signature | 8 | 10 | no | 145x77 | 71,43 | on the game's units/rifleman.png: yanked out of cover |
| `death` | death | 6 | 8 | no | 65x52 | 26,38 | dies |

## Mechanisms modelled

STRANGLER frame builder for the handoff (derived from the approved concept model blight_strangler.py). Frame params: lean (stalk pitch about its base; negative leans forward), roll, z, legs {i: (dx, dy, lift)} for the five root legs, coil (crown coil radius scale), phase (coil twist phase), cords [(i, (x, y, z), progress, sag)] cords fired from crown slot i (0..8) toward a target point, cocoon (x, y) a wrapped soldier-sized cocoon on the ground, dead (0..1 cords go slack and the stalk topples), fx (blight_animfx effects).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/snare_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 3.6 m in front: snared, reeled in and wrapped

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/reel_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 5.5 m in front: yanked out of cover

## Known limits

- `snare`: the cocoon in frames 6-7 is the wrapped soldier (part of the sprite)
- `recoil`: cords pulled in tight: played under fire (fire cuts its cords)

## Build

```
python3 tools/art/blight/blight_handoff.py frames strangler
python3 tools/art/blight/blight_handoff.py render strangler
python3 tools/art/blight/blight_handoff.py sheets strangler
python3 tools/art/blight/blight_handoff.py previews strangler
python3 tools/art/blight/blight_handoff.py doc strangler
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
