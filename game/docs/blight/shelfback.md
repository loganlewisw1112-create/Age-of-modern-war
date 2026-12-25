# Shelfback (`shelfback`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Mid-tier frontline Fungal Horror: a headless, plated brute that knuckle-walks on club arms, smashes infantry, dents light armour, sheds plates as it soaks hits, and pins light vehicles.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_shelfback_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/shelfback/` |
| GIF previews | `docs/blight/shelfback/preview/` |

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
| `idle` | idle | 4 | 5 | yes | 62x50 | 24,37 | idle loop |
| `plod` | move | 8 | 8 | yes | 68x53 | 30,37 | movement cycle |
| `smash` | attack | 6 | 10 | no | 83x63 | 37,45 | on the game's units/rifleman.png: crushed under the club |
| `hammer` | attack | 6 | 10 | no | 91x68 | 43,46 | on the game's units/a_apc.png: light armour dented |
| `shed` | defense | 6 | 8 | no | 69x51 | 28,36 | plates break off as it takes damage; play on heavy hits |
| `pin` | signature | 8 | 8 | no | 82x57 | 36,37 | on the game's units/a_apc.png: grabbed and held; frames 3-7 are the hold; loop them while the vehicle is pinned |
| `death` | death | 6 | 8 | no | 85x58 | 40,37 | dies |

## Mechanisms modelled

SHELFBACK frame builder for the handoff (derived from the approved concept model blight_shelfback.py). Frame params: pitch, roll, yaw, z, dx, dy (body), arms {s: key | (key1, key2, t)} (club-arm poses, s = -1 left, +1 right), hind {s: (dx, dy, lift)} (hind-foot offsets), lost (0..1 share of shelf plates broken off), sway (spore stalks), fx (blight_animfx effects). No victims are sculpted: the previews composite the game's own sprites.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/smash_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.3 m in front: crushed under the club

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/hammer_hit.gif`: the game's own `assets/generated/units/a_apc.png + wrecks/a_apc_wreck.png (game source, g71 branch)` at 4.7 m in front: light armour dented
- `preview/pin_hit.gif`: the game's own `assets/generated/units/a_apc.png + wrecks/a_apc_wreck.png (game source, g71 branch)` at 4.75 m in front: grabbed and held

## Known limits

- `pin`: frames 3-7 are the hold; loop them while the vehicle is pinned
- `shed`: plates break off as it takes damage; play on heavy hits

## Build

```
python3 tools/art/blight/blight_handoff.py frames shelfback
python3 tools/art/blight/blight_handoff.py render shelfback
python3 tools/art/blight/blight_handoff.py sheets shelfback
python3 tools/art/blight/blight_handoff.py previews shelfback
python3 tools/art/blight/blight_handoff.py doc shelfback
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
