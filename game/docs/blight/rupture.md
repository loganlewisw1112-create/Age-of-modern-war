# Rupture (`rupture`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Weak-tier suicide War-bug: a skittering bug swollen with pressurised acid and bone shrapnel, its shell stretched to splitting; sprints into a squad and bursts, shredding everyone around it.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_rupture_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/rupture/` |
| GIF previews | `docs/blight/rupture/preview/` |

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
| `idle` | idle | 4 | 6 | yes | 35x24 | 16,16 | idle loop |
| `skitter` | move | 8 | 14 | yes | 38x26 | 18,16 | movement cycle |
| `burst` | attack | 6 | 12 | no | 70x46 | 29,30 | on the game's units/rifleman.png: shredded by the burst |
| `hunch` | defense | 4 | 6 | yes | 35x23 | 17,14 | defensive stance |
| `chain_burst` | signature | 8 | 10 | no | 75x53 | 31,36 | on the game's units/rifleman.png: caught in the blast; its blast sets off other Ruptures in range (each plays chain_burst) |
| `death` | death | 6 | 10 | no | 47x36 | 18,25 | killed, it still bursts |

## Mechanisms modelled

RUPTURE frame builder for the handoff (derived from the approved concept model blight_rupture.py). Rig params (blight_bugrig) plus: swell (shell stretch), burst (0 alive, >0 = blast radius in m: the bug is gone, shrapnel and acid fly), shell (bool: burst shell pieces lie on the ground), pool (acid pool radius).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/burst_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 1.6 m in front: shredded by the burst
- `preview/chain_burst_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.2 m in front: caught in the blast

## Known limits

- `chain_burst`: its blast sets off other Ruptures in range (each plays chain_burst)
- `death`: killed, it still bursts

## Build

```
python3 tools/art/blight/blight_handoff.py frames rupture
python3 tools/art/blight/blight_handoff.py render rupture
python3 tools/art/blight/blight_handoff.py sheets rupture
python3 tools/art/blight/blight_handoff.py previews rupture
python3 tools/art/blight/blight_handoff.py doc rupture
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
