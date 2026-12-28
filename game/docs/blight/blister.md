# Blister (`blister`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Weak-tier spore-bomb Fungal Horror: a waddling see-through sac that leaks an infecting haze, spurts spores when punctured, and bursts into a big spore cloud on death or on command.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_blister_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/blister/` |
| GIF previews | `docs/blight/blister/preview/` |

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
| `idle` | idle | 4 | 6 | yes | 66x47 | 27,32 | idle loop |
| `waddle` | move | 8 | 8 | yes | 58x44 | 22,32 | movement cycle |
| `leak` | attack | 6 | 8 | no | 109x68 | 49,43 | on the game's units/rifleman.png: chokes in the haze and is infected; frames 3-5 hold the haze plume; loop them while leaking |
| `puncture` | defense | 4 | 8 | no | 74x52 | 31,33 | play on each hit: the hole squirts spores |
| `detonate` | signature | 8 | 10 | no | 100x77 | 37,57 | on the game's units/rifleman.png: caught in the burst; player-triggered; same burst as death |
| `death` | death | 6 | 8 | no | 94x72 | 38,52 | dies |

## Mechanisms modelled

BLISTER frame builder for the handoff (derived from the approved concept model blight_blister.py). Frame params: sc (sx, sy, sz) sac swell/sag, pitch, roll, z, dx (body), legs {i: (dx, dy, lift)} for the six root-legs, popped (False | "flaps" | "dead"), swirl (phase of the spore smoke inside the sac), vent (pucker 0..1), holes [(x, y, z)] punctures, fx (blight_animfx effects), fxseed.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/detonate_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 2.7 m in front: caught in the burst

Hits (by design the target is wounded, pinned, suppressed, infected or damaged, not killed, in one play):

- `preview/leak_hit.gif`: the game's own `assets/generated/units/rifleman.png` at 2.9 m in front: chokes in the haze and is infected

## Known limits

- `leak`: frames 3-5 hold the haze plume; loop them while leaking
- `puncture`: play on each hit: the hole squirts spores
- `detonate`: player-triggered; same burst as death

## Build

```
python3 tools/art/blight/blight_handoff.py frames blister
python3 tools/art/blight/blight_handoff.py render blister
python3 tools/art/blight/blight_handoff.py sheets blister
python3 tools/art/blight/blight_handoff.py previews blister
python3 tools/art/blight/blight_handoff.py doc blister
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
