# Lobber (`lobber`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier artillery War-bug: car-sized, a swollen abdomen raised like a mortar tube on four thick legs; lobs acid-and-spore sacs in high arcs at long range; the splash burns and infects. Barrage: a rolling salvo.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_lobber_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/lobber/` |
| GIF previews | `docs/blight/lobber/preview/` |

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
| `idle` | idle | 4 | 4 | yes | 81x60 | 31,44 | idle loop |
| `walk` | move | 8 | 7 | yes | 83x63 | 34,45 | movement cycle |
| `lob` | attack | 8 | 8 | no | 187x112 | 88,69 | on the game's units/rifleman.png: burned and infected by the splash; long range: the game can fly the sac as a projectile instead (frames 2-5 show the arc) |
| `brace` | defense | 4 | 4 | yes | 76x58 | 31,42 | defensive stance |
| `barrage` | signature | 8 | 8 | no | 179x113 | 86,70 | on the game's units/rifleman.png: caught under the barrage |
| `death` | death | 6 | 8 | no | 86x64 | 35,45 | dies |

## Mechanisms modelled

LOBBER frame builder for the handoff (derived from the approved concept model blight_lobber.py). Rig params (blight_bugrig; two thick leg pairs) plus: tilt (mortar-abdomen raise, rad), pump (abdomen swell), globs [(x, y, z)] acid-and-spore sacs in flight, ruptured (bool: the abdomen burst open, dead), far, high.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/lob_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 6.2 m in front: burned and infected by the splash
- `preview/barrage_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 6.3 m in front: caught under the barrage

## Known limits

- `lob`: long range: the game can fly the sac as a projectile instead (frames 2-5 show the arc)

## Build

```
python3 tools/art/blight/blight_handoff.py frames lobber
python3 tools/art/blight/blight_handoff.py render lobber
python3 tools/art/blight/blight_handoff.py sheets lobber
python3 tools/art/blight/blight_handoff.py previews lobber
python3 tools/art/blight/blight_handoff.py doc lobber
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
