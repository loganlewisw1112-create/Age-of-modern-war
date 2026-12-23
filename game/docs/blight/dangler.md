# Dangler (`dangler`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Elite-tier Flyer: a huge floating squid-like monstrosity with a crusted mantle, glowing eyes, a ring of hooked sucker arms round a toothed beak, feeding tentacles and an acid siphon. Drops onto squads and vehicles to crush them, slaps, squeezes until they burst, and feeds its beak. Overwatch: sees a huge area; its arms catch drones.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_dangler_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/dangler/` |
| GIF previews | `docs/blight/dangler/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 166x152 | 44,125 | idle loop |
| `drift` | move | 8 | 6 | yes | 190x162 | 65,126 | movement cycle |
| `crush` | attack | 8 | 10 | no | 182x159 | 55,130 | on the game's units/a_apc.png: crushed under the drop |
| `slap` | attack | 6 | 10 | no | 172x154 | 53,125 | on the game's units/rifleman.png: flung through the air |
| `squeeze` | attack | 8 | 8 | no | 164x151 | 45,124 | on the game's units/rifleman.png: squeezed until he bursts |
| `feed` | attack | 8 | 8 | no | 164x151 | 45,124 | on the game's units/rifleman.png: fed to the beak; the beak takes the soldier at frames 6-7; the siphon sprays acid on the last frame |
| `tuck` | defense | 4 | 4 | yes | 164x156 | 42,129 | defensive stance |
| `overwatch` | signature | 6 | 6 | yes | 173x157 | 49,128 | a large sight radius; drones that come close are caught by the arms |
| `death` | death | 6 | 8 | no | 191x161 | 72,124 | dies |

## Mechanisms modelled

DANGLER frame builder for the handoff (derived from the approved concept model blight_dangler.py, squid redesign 2026-12-12). Frame params: c (mantle centre), pitch, roll, yaw (mantle tilt), fin (fin ripple, rad), glow (eyes lit), arms: "hang" (dangling, swaying with phase) | "trail" (streaming behind) | "spread" (splayed to the ground around it) | "up" (raised, ready to slam) | "tuck" (curled up round the head), phase, skip [k] arms not drawn in the ring (used by an attack), reach [((x, y, z), r0)] arms thrown to points (club tips), coils [((x, y, z), radius, turns, height)] an arm wound round a target, sweep (None | 0..1 an arm sweeping through a squad), feed [(x, y, z)] feeding tentacles drawing a target up to the beak, acid (None | (x, y) siphon spray target), fx, fxseed, high, far.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/crush_kill.gif`: the game's own `assets/generated/units/a_apc.png + wrecks/a_apc_wreck.png (game source, g71 branch)` at 0.9 m in front: crushed under the drop
- `preview/slap_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 3.4 m in front: flung through the air
- `preview/squeeze_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.6 m in front: squeezed until he bursts
- `preview/feed_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.0 m in front: fed to the beak

## Known limits

- `feed`: the beak takes the soldier at frames 6-7; the siphon sprays acid on the last frame
- `overwatch`: a large sight radius; drones that come close are caught by the arms

## Build

```
python3 tools/art/blight/blight_handoff.py frames dangler
python3 tools/art/blight/blight_handoff.py render dangler
python3 tools/art/blight/blight_handoff.py sheets dangler
python3 tools/art/blight/blight_handoff.py previews dangler
python3 tools/art/blight/blight_handoff.py doc dangler
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
