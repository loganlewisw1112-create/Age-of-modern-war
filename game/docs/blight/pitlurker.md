# Pitlurker (`pitlurker`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier ambusher War-bug: a trapdoor-spider bug that waits in a pit under a lid of earth; bursts out, drags a soldier under, and the lid shuts over the hole. Dig In: makes a new pit.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_pitlurker_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/pitlurker/` |
| GIF previews | `docs/blight/pitlurker/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 64x42 | 32,25 | idle loop |
| `walk` | move | 8 | 10 | yes | 71x43 | 35,25 | movement cycle |
| `ambush` | attack | 8 | 10 | no | 65x45 | 29,29 | on the game's units/rifleman.png: dragged into the pit; plays from hide; ends back in hide |
| `hide` | defense | 4 | 4 | yes | 40x22 | 20,11 | in its pit: only the lid and the eyes glinting under it show |
| `dig_in` | signature | 8 | 8 | no | 64x42 | 32,25 | signature ability |
| `death` | death | 6 | 10 | no | 64x46 | 32,29 | dies |

## Mechanisms modelled

PITLURKER frame builder for the handoff (derived from the approved concept model blight_pitlurker.py). Rig params (blight_bugrig; four leg pairs) plus: reach (leg spread), curled (0..1 legs drawn in, dead), sink (0..1 the spider sinks into its pit), lid (None | (x, z, tilt) the trapdoor lid of earth), pit (bool: a dark pit mouth), gape (fangs), peek (bool: glowing eyes under the closed lid).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/ambush_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 1.7 m in front: dragged into the pit

## Known limits

- `hide`: in its pit: only the lid and the eyes glinting under it show
- `ambush`: plays from hide; ends back in hide

## Build

```
python3 tools/art/blight/blight_handoff.py frames pitlurker
python3 tools/art/blight/blight_handoff.py render pitlurker
python3 tools/art/blight/blight_handoff.py sheets pitlurker
python3 tools/art/blight/blight_handoff.py previews pitlurker
python3 tools/art/blight/blight_handoff.py doc pitlurker
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
