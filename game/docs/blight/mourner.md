# Mourner (`mourner`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier terror War-bug: a hunched bug whose carapace is a crust of fused human faces, mouths open and moaning, walking on legs that end in human hands; claws, and a moaning aura (Dirge) that breaks morale.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_mourner_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/mourner/` |
| GIF previews | `docs/blight/mourner/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 53x40 | 25,27 | idle loop |
| `crawl` | move | 8 | 8 | yes | 56x41 | 27,27 | movement cycle |
| `claw` | attack | 6 | 10 | no | 73x49 | 34,31 | on the game's units/rifleman.png: torn down by the hands |
| `huddle` | defense | 4 | 5 | yes | 50x38 | 24,25 | defensive stance |
| `dirge` | signature | 6 | 6 | no | 108x59 | 54,40 | on the game's units/rifleman.png: morale breaks; frames 2-4 hold the moan; loop them while the aura is on. The moan wave is the see-through mourner_dirge_fog.png layer (draw it over the sprite, same cell and pivot) |
| `death` | death | 6 | 8 | no | 59x44 | 25,31 | dies |

## Mechanisms modelled

MOURNER frame builder for the handoff (derived from the approved concept model blight_mourner.py). Rig params (blight_bugrig; three leg pairs ending in human hands) plus: dirge (0..1 the fused faces' mouths gape and glow: the moaning aura), front (None | (x, y_abs, z) the front hands lifted / slammed to a point), scream (head face), aura ([radius, ...] rings of the Dirge moan wave: soft see-through puffs collected in FOGS, rendered as the set's fog layer).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/claw_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.15 m in front: torn down by the hands

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/dirge_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 2.6 m in front: morale breaks

## Known limits

- `dirge`: frames 2-4 hold the moan; loop them while the aura is on. The moan wave is the see-through mourner_dirge_fog.png layer (draw it over the sprite, same cell and pivot)
- See-through layer: `mourner_<set>_fog.png` (and `@2x`) for `dirge`; draw it over the unit sprite (and anything under it), same cell and pivot, straight alpha.

## Build

```
python3 tools/art/blight/blight_handoff.py frames mourner
python3 tools/art/blight/blight_handoff.py render mourner
python3 tools/art/blight/blight_handoff.py sheets mourner
python3 tools/art/blight/blight_handoff.py previews mourner
python3 tools/art/blight/blight_handoff.py doc mourner
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
