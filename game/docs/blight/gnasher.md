# Gnasher (`gnasher`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Weak-tier horde Fungal Horror: lopes in packs, lunges and bites, tears chunks.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_gnasher_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/gnasher/` |
| GIF previews | `docs/blight/gnasher/preview/` |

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
| `idle` | idle | 4 | 6 | yes | 68x51 | 29,35 | idle loop |
| `lope` | move | 8 | 10 | yes | 75x54 | 34,36 | movement cycle |
| `bite` | attack | 6 | 10 | no | 89x56 | 41,36 | on the game's units/rifleman.png |
| `maul` | attack | 6 | 10 | no | 74x50 | 34,32 | on the game's units/rifleman.png |
| `cower` | defense | 4 | 6 | yes | 63x46 | 24,33 | defensive stance |
| `pounce` | signature | 8 | 10 | no | 134x78 | 62,46 | on the game's units/rifleman.png |
| `death` | death | 6 | 8 | no | 71x51 | 29,35 | dies |

## Mechanisms modelled

GNASHER (Fungal Horror, weak tier, horde). Spec: a squat, wet puffball body with no eyes, split by a vertical mouth lined with hardened spore-spines and raw red gill folds; loping on thick root-limbs; bites tear chunks. Redo brief (owner, 2026-12-11): smooth high detail, scarier silhouette, more gore, slime and texture. Silhouette: low front, swollen knobby back bristling with crooked spore stalks, a maw that splits the whole front, long hooked fangs, spider-splayed jointed root-legs with hooked claws.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/bite_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.25 m in front
- `preview/maul_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.15 m in front
- `preview/pounce_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 4.6 m in front

## Known limits

- None known.

## Build

```
python3 tools/art/blight/blight_handoff.py frames gnasher
python3 tools/art/blight/blight_handoff.py render gnasher
python3 tools/art/blight/blight_handoff.py sheets gnasher
python3 tools/art/blight/blight_handoff.py previews gnasher
python3 tools/art/blight/blight_handoff.py doc gnasher
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
