# Maw Root (`mawroot`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier ambusher Fungal Horror: a hidden mound that erupts into a car-sized ring of tooth petals under soldiers or animals and drags them below. Relocates by burrowing.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_mawroot_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/mawroot/` |
| GIF previews | `docs/blight/mawroot/preview/` |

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
| `idle` | idle | 4 | 3 | yes | 66x34 | 33,17 | hidden: the game keeps it invisible to the enemy until it strikes |
| `tunnel` | move | 8 | 6 | yes | 58x32 | 28,18 | travelling underground (mask-exempt set) |
| `erupt` | attack | 8 | 10 | no | 75x48 | 33,31 | on the game's units/rifleman.png: erupted under, dragged below |
| `hide` | defense | 4 | 4 | yes | 60x32 | 30,16 | defensive stance |
| `burrow` | signature | 8 | 8 | no | 66x39 | 33,22 | frames 0-3 sink at the old spot, frames 4-7 surface at the new one |
| `death` | death | 6 | 8 | no | 75x49 | 33,32 | dies |

## Mechanisms modelled

MAW ROOT frame builder for the handoff (derived from the approved concept model blight_mawroot.py). Frame params: rise (0 = hidden mound, 1 = erupted throat and petals), pitch (petal tilt once risen: 0.6 thrown open, 1.5 upright, 2.1 closed over the throat), wilt (0..1 death: petals fall flat outward, the throat becomes a pit), sink (0..1 the whole thing sinks into the ground: burrowing), heave (mound bulge), dirt (bool: dirt thrown up), fx (blight_animfx effects).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/erupt_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 0.15 m in front: erupted under, dragged below

## Known limits

- `idle`: hidden: the game keeps it invisible to the enemy until it strikes
- `tunnel`: travelling underground (mask-exempt set)
- `burrow`: frames 0-3 sink at the old spot, frames 4-7 surface at the new one

## Build

```
python3 tools/art/blight/blight_handoff.py frames mawroot
python3 tools/art/blight/blight_handoff.py render mawroot
python3 tools/art/blight/blight_handoff.py sheets mawroot
python3 tools/art/blight/blight_handoff.py previews mawroot
python3 tools/art/blight/blight_handoff.py doc mawroot
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
