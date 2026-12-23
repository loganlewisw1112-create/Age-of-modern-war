# Shroudwalker (`shroudwalker`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Titan: the tallest thing on the field, a vast ribbed body hidden in a permanent spore fog on six impossibly long stilt-legs; sticky tendrils haul soldiers up into the fog and tear them apart, a stilt-leg spears tanks, parasites rain onto squads. Shroud: blankets the ground in spore fog.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_shroudwalker_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/shroudwalker/` |
| GIF previews | `docs/blight/shroudwalker/preview/` |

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
| `idle` | idle | 4 | 3 | yes | 525x492 | 175,403 | idle loop |
| `stride` | move | 8 | 4 | yes | 546x518 | 196,421 | movement cycle |
| `snatch` | attack | 8 | 6 | no | 525x492 | 175,403 | on the game's units/rifleman.png: hauled up into the fog and eaten; the soldier is hauled up into the fog (hidden by it) and chewed remains rain back down |
| `skewer` | attack | 6 | 6 | no | 566x532 | 216,434 | on the game's units/mbt.png: speared by a stilt-leg |
| `rip` | attack | 6 | 6 | no | 525x492 | 175,403 | on the game's units/rifleman.png: torn in half in mid-air |
| `rain` | attack | 6 | 6 | no | 525x501 | 175,403 | on the game's units/rifleman.png: parasites drop on the squad |
| `hunch` | defense | 4 | 3 | yes | 525x491 | 175,402 | defensive stance |
| `shroud` | signature | 6 | 4 | no | 614x523 | 264,403 | hold the last frame while the Shroud lasts |
| `death` | death | 6 | 4 | no | 530x492 | 180,403 | dies |

## Mechanisms modelled

SHROUDWALKER frame builder (handoff), from the approved concept blight_shroudwalker.py (fungal Titan: a vast ribbed body hidden in a permanent spore fog on six impossibly long stilt-legs; sticky tendrils sweep the ground; parasites cling to its legs). Fog is not sculpted: FOGS collects soft transparent puffs that the handoff renders as a separate see-through fog layer over the sprite (<set>_fog.png). Params: c (body centre), sway (tendril sway, m), phase, legs {i: (dx, dy, lift)} stilt-foot offsets, stab (None | (x, y, z): leg 0's lower leg becomes a bone spike driven to that point), haul [(x, y, z)] tendrils hauling things up into the fog, drop [(x, y, z)] parasites dropping off the legs, shroud (0 | radius: the ground-level Shroud fog), collapse (0..1 death), fogseed (puff drift per frame), fx, fxseed.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/snatch_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 12.0 m in front: hauled up into the fog and eaten
- `preview/skewer_kill.gif`: the game's own `assets/generated/units/mbt.png + wrecks/mbt_wreck.png` at 15.6 m in front: speared by a stilt-leg
- `preview/rip_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 11.0 m in front: torn in half in mid-air
- `preview/rain_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 12.0 m in front: parasites drop on the squad

## Known limits

- `fog`: every set has a see-through fog layer (<set>_fog.png, @2x): draw it over the unit sprite (and anything under it)
- `snatch`: the soldier is hauled up into the fog (hidden by it) and chewed remains rain back down
- `shroud`: hold the last frame while the Shroud lasts
- See-through layer: `shroudwalker_<set>_fog.png` (and `@2x`) for `idle`, `stride`, `snatch`, `skewer`, `rip`, `rain`, `hunch`, `shroud`, `death`; draw it over the unit sprite (and anything under it), same cell and pivot, straight alpha.

## Build

```
python3 tools/art/blight/blight_handoff.py frames shroudwalker
python3 tools/art/blight/blight_handoff.py render shroudwalker
python3 tools/art/blight/blight_handoff.py sheets shroudwalker
python3 tools/art/blight/blight_handoff.py previews shroudwalker
python3 tools/art/blight/blight_handoff.py doc shroudwalker
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
