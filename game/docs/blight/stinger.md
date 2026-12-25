# Stinger (`stinger`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier scorpion War-bug: armoured, with crushing pincers and a spore-bulb sting; pins a soldier in its pincers and stings him. Fast Turn: the sting makes victims turn within seconds.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_stinger_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/stinger/` |
| GIF previews | `docs/blight/stinger/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 75x54 | 34,35 | idle loop |
| `scuttle` | move | 8 | 10 | yes | 76x54 | 34,35 | movement cycle |
| `pinch` | attack | 6 | 10 | no | 84x62 | 38,40 | on the game's units/rifleman.png: crushed in the pincer |
| `brace` | defense | 4 | 5 | yes | 72x56 | 30,39 | defensive stance |
| `sting` | signature | 8 | 10 | no | 81x61 | 36,40 | on the game's units/rifleman.png: stung: turns within seconds |
| `death` | death | 6 | 10 | no | 98x63 | 41,40 | dies |

## Mechanisms modelled

STINGER frame builder for the handoff (derived from the approved concept model blight_stinger.py). Rig params (blight_bugrig; four leg pairs) plus: tail key | (key1, key2, t) (rest, raised, strike, dead), claws {s: key | (key1, key2, t)} pincer poses (rest, open, grab, crush, guard), bulb (spore-bulb swell).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/pinch_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.3 m in front: crushed in the pincer

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/sting_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 2.15 m in front: stung: turns within seconds

## Known limits

- None known.

## Build

```
python3 tools/art/blight/blight_handoff.py frames stinger
python3 tools/art/blight/blight_handoff.py render stinger
python3 tools/art/blight/blight_handoff.py sheets stinger
python3 tools/art/blight/blight_handoff.py previews stinger
python3 tools/art/blight/blight_handoff.py doc stinger
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
