# Melter (`melter`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier anti-tank Fungal Horror: a crusted digestion chamber on six spiked legs that hoses digestive slurry through a lamprey funnel, dissolving armour and crews.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_melter_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/melter/` |
| GIF previews | `docs/blight/melter/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 103x71 | 48,47 | idle loop |
| `crawl` | move | 8 | 8 | yes | 95x69 | 40,48 | movement cycle |
| `spray` | attack | 8 | 10 | no | 167x96 | 77,58 | on the game's units/mbt.png: armour dissolved; frames 3-5 hold the stream on target; loop them while firing |
| `brace` | defense | 4 | 6 | yes | 90x65 | 40,44 | turns the hard crust to the threat; the soft chamber stays exposed to the sides and rear |
| `splash` | signature | 8 | 10 | no | 169x98 | 81,58 | on the game's units/rifleman.png: caught under the splash |
| `death` | death | 6 | 8 | no | 103x72 | 48,48 | dies |

## Mechanisms modelled

MELTER frame builder for the handoff (derived from the approved concept model blight_melter.py). Frame params: pitch, roll, yaw, z, dx (body), cs (chamber swell), flare (funnel flare), legs {(fi, s): (dx, dy, lift)} for the six legs (fi 0 front .. 2 rear, s side), splay (0..1, legs spread flat as in death), gash (0..1, side rupture), arc (x_end, progress 0..1, width) slurry stream from the funnel to the ground, glob (x, z, r) a flying slurry glob, drool (0..1), far (x extent of the sculpt box), fx (blight_animfx effects; slurry pools use mat "slurry").

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/spray_kill.gif`: the game's own `assets/generated/units/mbt.png + wrecks/mbt_wreck.png` at 7.4 m in front: armour dissolved
- `preview/splash_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 4.6 m in front: caught under the splash

## Known limits

- `spray`: frames 3-5 hold the stream on target; loop them while firing
- `brace`: turns the hard crust to the threat; the soft chamber stays exposed to the sides and rear

## Build

```
python3 tools/art/blight/blight_handoff.py frames melter
python3 tools/art/blight/blight_handoff.py render melter
python3 tools/art/blight/blight_handoff.py sheets melter
python3 tools/art/blight/blight_handoff.py previews melter
python3 tools/art/blight/blight_handoff.py doc melter
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
