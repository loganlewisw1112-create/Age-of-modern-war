# Broodcap (`broodcap`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier carrier Fungal Horror, bigger than a tank: a giant mushroom cap on a forest of root-legs, its gills heavy with half-grown Gnashers in sacs. Tramples, and drops a Gnasher pack on command.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_broodcap_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/broodcap/` |
| GIF previews | `docs/blight/broodcap/preview/` |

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
| `idle` | idle | 4 | 4 | yes | 166x138 | 51,107 | idle loop |
| `stride` | move | 8 | 6 | yes | 173x139 | 56,108 | movement cycle |
| `trample` | attack | 6 | 8 | no | 186x144 | 71,109 | on the game's units/rifleman.png: stamped flat |
| `hunker` | defense | 4 | 4 | yes | 163x130 | 54,100 | defensive stance |
| `drop_brood` | signature | 8 | 8 | no | 176x139 | 62,107 | the dropped Gnashers become real Gnasher units at the last frame (spawn them at the young's positions) |
| `death` | death | 6 | 6 | no | 184x143 | 70,107 | the half-grown Gnashers spilled in frames 4-5 likewise hand over to Gnasher units |

## Mechanisms modelled

BROODCAP frame builder for the handoff (derived from the approved concept model blight_broodcap.py). Frame params: pitch, roll, yaw, z, dx (the stem, cap and hip ring, pivoting at the stem base), legs {i: (dx, dy, lift)} foot offsets for the 12 root-legs, raise {i: (fx, fy, fz, kz)} absolute foot (and knee height) for a lifted leg, bend (0..1 knees splay out as the body drops), torn [sac indices] torn open, pulse (sac swell), young [(x, y, z, yaw, s)] half-grown Gnashers (falling, landing or running), collapsed (True: the concept's collapsed-cap death model), fx (blight_animfx effects).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/trample_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 4.8 m in front: stamped flat

## Known limits

- `drop_brood`: the dropped Gnashers become real Gnasher units at the last frame (spawn them at the young's positions)
- `death`: the half-grown Gnashers spilled in frames 4-5 likewise hand over to Gnasher units

## Build

```
python3 tools/art/blight/blight_handoff.py frames broodcap
python3 tools/art/blight/blight_handoff.py render broodcap
python3 tools/art/blight/blight_handoff.py sheets broodcap
python3 tools/art/blight/blight_handoff.py previews broodcap
python3 tools/art/blight/blight_handoff.py doc broodcap
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
