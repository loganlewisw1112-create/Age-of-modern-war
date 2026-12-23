# Snatcher (`snatcher`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier Flyer: a big winged bug with hooked grasping forelegs; snatches a soldier off the ground and carries him up. Drop: lets go from height.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_snatcher_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/snatcher/` |
| GIF previews | `docs/blight/snatcher/preview/` |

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
| `idle` | idle | 4 | 10 | yes | 89x76 | 26,60 | idle loop |
| `fly` | move | 8 | 12 | yes | 88x75 | 26,59 | movement cycle |
| `grab` | attack | 6 | 10 | no | 102x82 | 34,63 | on the game's units/rifleman.png: snatched |
| `evade` | defense | 4 | 10 | yes | 93x83 | 25,66 | defensive stance |
| `drop` | signature | 8 | 10 | no | 108x88 | 33,69 | on the game's units/rifleman.png: dropped from height; plays straight after grab; the soldier falls from the height it was carried to |
| `death` | death | 6 | 10 | no | 89x70 | 28,54 | dies |

## Mechanisms modelled

SNATCHER frame builder (handoff), from the approved concept blight_snatcher.py. Params: c (body centre), pitch, flap (-1..1 wing stroke), grip (0..1 hooked forelegs closed on a load below), dead (0..1 fallen, wings crumpled), fx, fxseed, high.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/drop_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 1.75 m in front: dropped from height

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/grab_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 1.75 m in front: snatched

## Known limits

- `drop`: plays straight after grab; the soldier falls from the height it was carried to

## Build

```
python3 tools/art/blight/blight_handoff.py frames snatcher
python3 tools/art/blight/blight_handoff.py render snatcher
python3 tools/art/blight/blight_handoff.py sheets snatcher
python3 tools/art/blight/blight_handoff.py previews snatcher
python3 tools/art/blight/blight_handoff.py doc snatcher
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
