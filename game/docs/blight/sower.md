# Sower (`sower`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier strategic launcher War-bug: a giant black centipede-bug with molten veins and a row of pod-launching vents along its spine; very slow; roots its many legs down to fire. Seed Pod: a pod lands among the enemy and cracks into a new Nest.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_sower_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/sower/` |
| GIF previews | `docs/blight/sower/preview/` |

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
| `idle` | idle | 4 | 4 | yes | 147x80 | 70,45 | idle loop |
| `crawl` | move | 8 | 6 | yes | 147x83 | 70,47 | movement cycle |
| `launch` | attack | 8 | 8 | no | 154x112 | 70,77 | pods leave the frame upward; the game flies them as projectiles to the target |
| `root` | defense | 4 | 4 | yes | 146x79 | 70,44 | defensive stance |
| `seed_pod` | signature | 8 | 8 | no | 163x126 | 70,91 | the pod leaves the frame upward; where it lands, the Nest structure takes over (structures are a separate handoff) |
| `death` | death | 6 | 6 | no | 147x81 | 70,46 | dies |

## Mechanisms modelled

SOWER frame builder for the handoff (derived from the approved concept model blight_sower.py, redesign 2026-12-12). Rig params (dx, z, fold, fx) plus: wave (phase of the body wave travelling down the spine), amp (wave amplitude, m), arch (0..1 the spine arches up to fire), rooted (0..1 legs dug in), legs_t (gait phase), pods [(i, h)] pods leaving vent i at height h above it, spilled (bool: unripe pods spilled, dead), split (0..1 death: spine split).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

None. The Sower's pods leave the frame upward and the game flies them as projectiles; the pod impact and the Nest it grows into belong to the parked structures and pods handoff.

## Known limits

- `launch`: pods leave the frame upward; the game flies them as projectiles to the target
- `seed_pod`: the pod leaves the frame upward; where it lands, the Nest structure takes over (structures are a separate handoff)
- No on-target preview (see above).

## Build

```
python3 tools/art/blight/blight_handoff.py frames sower
python3 tools/art/blight/blight_handoff.py render sower
python3 tools/art/blight/blight_handoff.py sheets sower
python3 tools/art/blight/blight_handoff.py previews sower
python3 tools/art/blight/blight_handoff.py doc sower
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
