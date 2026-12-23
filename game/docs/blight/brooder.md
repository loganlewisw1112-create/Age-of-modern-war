# Brooder (`brooder`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier egg-layer War-bug: a long bug dragging a swollen egg-sac abdomen with pods ripening under the skin; slow, avoids fights. Lay Pods: plants pods inside a Brain's radius that hatch units.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_brooder_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/brooder/` |
| GIF previews | `docs/blight/brooder/preview/` |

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
| `idle` | idle | 4 | 4 | yes | 98x53 | 46,30 | idle loop |
| `crawl` | move | 8 | 7 | yes | 98x53 | 46,30 | movement cycle |
| `bite` | attack | 6 | 10 | no | 99x58 | 45,35 | on the game's units/rifleman.png: head taken off |
| `curl` | defense | 4 | 4 | yes | 97x53 | 46,30 | the egg sac is a big soft weak spot |
| `lay_pods` | signature | 8 | 6 | no | 105x56 | 52,30 | the pods stay on the ground as part of the sprite here; the game should swap them for pod objects that hatch |
| `death` | death | 6 | 8 | no | 98x53 | 46,30 | dies |

## Mechanisms modelled

BROODER frame builder for the handoff (derived from the approved concept model blight_brooder.py). Rig params (blight_bugrig; three leg pairs) plus: gape (mandibles), sway (egg-sac swing, m), tail (tail-spike dip, m), laid [(x, y)] pods planted on the ground (with glowing tips), split (0..1 death: the sac splits, pods spill), pulse.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/bite_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.5 m in front: head taken off

## Known limits

- `lay_pods`: the pods stay on the ground as part of the sprite here; the game should swap them for pod objects that hatch
- `curl`: the egg sac is a big soft weak spot

## Build

```
python3 tools/art/blight/blight_handoff.py frames brooder
python3 tools/art/blight/blight_handoff.py render brooder
python3 tools/art/blight/blight_handoff.py sheets brooder
python3 tools/art/blight/blight_handoff.py previews brooder
python3 tools/art/blight/blight_handoff.py doc brooder
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
