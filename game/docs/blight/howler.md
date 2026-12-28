# Howler (`howler`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier terror and detection Fungal Horror: a cluster of hollow toothed organ-pipes on a skirt of root-tendrils. Its shriek panics infantry and ruins their aim; Listen bends the pipes to the ground to find hidden units.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_howler_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/howler/` |
| GIF previews | `docs/blight/howler/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 72x58 | 26,44 | idle loop |
| `creep` | move | 8 | 6 | yes | 75x61 | 29,45 | movement cycle |
| `shriek` | attack | 6 | 8 | no | 86x67 | 29,50 | on the game's units/rifleman.png: panics and breaks; no direct damage: the target panics (rifleman stumble, cower, back away) |
| `huddle` | defense | 4 | 5 | yes | 60x51 | 26,37 | defensive stance |
| `listen` | signature | 6 | 6 | no | 74x56 | 27,41 | frames 3-5 are the hold; loop them while listening |
| `death` | death | 6 | 8 | no | 71x57 | 26,42 | dies |

## Mechanisms modelled

HOWLER frame builder for the handoff (derived from the approved concept model blight_howler.py). Frame params: z, dx (body), lean (lx, ly) extra lean of every pipe, sway (amplitude) and phase (per-pipe sway phase), flare (mouth flare), bend (0..1 Listen: pipes bend down to the ground), huddle (0..1 pipes pull together and shorten), crack (0..1 death: pipes crack, shorten and topple outward), ripple (skirt tendril wave phase), reach (skirt reach forward, m), shriek (0..1 sound-burst rings at the mouths), fx (blight_animfx effects).

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/shriek_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 3.3 m in front: panics and breaks

## Known limits

- `listen`: frames 3-5 are the hold; loop them while listening
- `shriek`: no direct damage: the target panics (rifleman stumble, cower, back away)

## Build

```
python3 tools/art/blight/blight_handoff.py frames howler
python3 tools/art/blight/blight_handoff.py render howler
python3 tools/art/blight/blight_handoff.py sheets howler
python3 tools/art/blight/blight_handoff.py previews howler
python3 tools/art/blight/blight_handoff.py doc howler
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
