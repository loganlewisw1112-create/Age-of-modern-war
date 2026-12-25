# Hatchripper (`hatchripper`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier Lasher with drill-tipped tentacles; bores through soldiers. Crew Kill: climbs onto a light vehicle and drills down through the hatch, killing the crew and leaving the vehicle intact.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_hatchripper_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/hatchripper/` |
| GIF previews | `docs/blight/hatchripper/preview/` |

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
| `idle` | idle | 4 | 8 | yes | 58x45 | 21,32 | idle loop |
| `skitter` | move | 8 | 14 | yes | 60x45 | 23,32 | movement cycle |
| `drill` | attack | 6 | 12 | no | 74x49 | 32,32 | on the game's units/rifleman.png: drilled through |
| `coil` | defense | 4 | 8 | yes | 55x41 | 20,29 | defensive stance |
| `crew_kill` | signature | 6 | 10 | no | 112x77 | 44,53 | on the game's units/a_apc.png: crew killed through the hatch; frames 2-5 loop on the vehicle until the crew is dead; the vehicle is left intact (neutral, recoverable) |
| `death` | death | 6 | 10 | no | 60x46 | 22,33 | dies |

## Mechanisms modelled

HATCHRIPPER frame builder (handoff), from the approved concept blight_hatchripper.py: a core with drill-tipped tentacles. Params: blight_lasherrig frame params; reach tentacles end in drills.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/drill_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 1.8 m in front: drilled through

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/crew_kill_hit.gif`: the game's own `assets/generated/units/a_apc.png + wrecks/a_apc_wreck.png (game source, g71 branch)` at 2.3 m in front: crew killed through the hatch

## Known limits

- `crew_kill`: frames 2-5 loop on the vehicle until the crew is dead; the vehicle is left intact (neutral, recoverable)

## Build

```
python3 tools/art/blight/blight_handoff.py frames hatchripper
python3 tools/art/blight/blight_handoff.py render hatchripper
python3 tools/art/blight/blight_handoff.py sheets hatchripper
python3 tools/art/blight/blight_handoff.py previews hatchripper
python3 tools/art/blight/blight_handoff.py doc hatchripper
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
