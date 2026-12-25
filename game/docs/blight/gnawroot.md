# Gnawroot (`gnawroot`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier siege Fungal Horror: a black-crusted trunk split by molten fissures. Roots itself, sends roots under buildings, walls and bunker floors, and spears soldiers with roots from below; Undermine collapses the building it eats.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_gnawroot_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/gnawroot/` |
| GIF previews | `docs/blight/gnawroot/preview/` |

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
| `idle` | idle | 4 | 4 | yes | 86x67 | 39,47 | idle loop |
| `shuffle` | move | 8 | 6 | yes | 94x71 | 46,47 | movement cycle |
| `gnaw` | attack | 8 | 8 | no | 134x78 | 65,46 | on the game's buildings/b_bunker_built.png: roots chew under the floor: the bunker starts to settle; frames 4-7 loop while the roots eat the building (damage over time) |
| `impale` | attack | 6 | 10 | no | 105x69 | 46,46 | on the game's units/rifleman.png: speared from below |
| `dig_in` | defense | 4 | 6 | no | 88x68 | 41,47 | roots itself: play when it stops; it cannot move while rooted (idle is the rooted state) |
| `undermine` | signature | 8 | 8 | no | 160x84 | 77,46 | on the game's buildings/b_bunker_built.png: the building collapses |
| `death` | death | 6 | 6 | no | 88x68 | 40,47 | dies |

## Mechanisms modelled

GNAWROOT frame builder for the handoff (derived from the approved concept model blight_gnawroot.py). Frame params: z, pitch, roll (trunk), lift (0 rooted .. 1 roots lifted off the ground to walk), legs {i: (dx, dy, lift)} offsets for the 13 root tips, reach (0..1 the three front roots arch out and dive under a target at x 4.4), heave (front roots thicken and arch higher), impale (x, y, h) a root spike erupting from the ground, pulse (fissure glow size), wither (0..1 death), fx (blight_animfx effects; concrete debris uses mat "concrete").

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/impale_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 3.0 m in front: speared from below
- `preview/undermine_kill.gif`: the game's own `assets/generated/buildings/b_bunker_built.png + wrecks/rubble_2.png (game source, g71 branch)` at 7.0 m in front: the building collapses

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/gnaw_hit.gif`: the game's own `assets/generated/buildings/b_bunker_built.png + wrecks/rubble_2.png (game source, g71 branch)` at 7.0 m in front: roots chew under the floor: the bunker starts to settle

## Known limits

- `gnaw`: frames 4-7 loop while the roots eat the building (damage over time)
- `dig_in`: roots itself: play when it stops; it cannot move while rooted (idle is the rooted state)

## Build

```
python3 tools/art/blight/blight_handoff.py frames gnawroot
python3 tools/art/blight/blight_handoff.py render gnawroot
python3 tools/art/blight/blight_handoff.py sheets gnawroot
python3 tools/art/blight/blight_handoff.py previews gnawroot
python3 tools/art/blight/blight_handoff.py doc gnawroot
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
