# Behemoth (`behemoth`)

Blight faction, as approved in the Blight spec and concept sheet. Art only: nothing is written under `assets/`, no unit
definition and no game code. Titan: a colossal beetle with tusks, fungus forests growing in its shell cracks and living mortar-mouths on its back; gores tanks, barrages squads with acid sacs and tramples them. Quake: rears up and slams the ground, caving in bunkers.

## Files

| What | Where |
|---|---|
| Frame builder (the approved concept model, posed per frame) | `tools/art/blight/blight_behemoth_anim.py` |
| Poses per frame, victims in the previews | `tools/art/blight/blight_shots.py` |
| Pipeline (frames, render, sheets, previews, doc) and renderer | `tools/art/blight/blight_handoff.py`, `blight_render.gd` |
| Sheets, @2x, masks, icon, soldier, manifest, contact sheet, concept sheet | `docs/blight/behemoth/` |
| GIF previews | `docs/blight/behemoth/preview/` |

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
| `idle` | idle | 4 | 3 | yes | 259x176 | 115,115 | idle loop |
| `march` | move | 8 | 5 | yes | 260x178 | 115,117 | movement cycle |
| `gore` | attack | 6 | 6 | no | 313x183 | 144,116 | on the game's units/mbt.png: tusked and thrown |
| `barrage` | attack | 8 | 6 | no | 376x243 | 165,163 | on the game's units/rifleman.png: acid sacs land |
| `trample` | attack | 6 | 6 | no | 279x181 | 123,118 | on the game's units/rifleman.png: stamped flat |
| `brace` | defense | 4 | 3 | yes | 251x168 | 115,108 | defensive stance |
| `quake` | signature | 6 | 6 | no | 353x208 | 169,124 | on the game's buildings/b_bunker_built.png: caved in |
| `death` | death | 6 | 5 | no | 258x175 | 115,115 | dies |

## Mechanisms modelled

BEHEMOTH frame builder (handoff), from the approved concept blight_behemoth.py (fungal Titan: a colossal beetle with tusks, fungus forests in its shell and living mortar-mouths on its back). Rig params (blight_bugrig; three leg pairs) plus: tusk (0..1 tusks lifted), fore (None | (x, y_abs, z) front leg pair raised / stamping), sacs [(x, y, z)] acid sacs in flight, mouths (mortar-mouth pump), far, high.

## On the game's own units (previews only)

The preview GIFs (`preview/<set>_kill.gif` or `_hit.gif`, side-on at 4x, facings 7 and 3) composite the game's own
sprites where each attack lands, using their own frames (rifleman `fire`, `die_*`, `knock`, `kdown`, `cower`; vehicles
`idle`, `damaged`, wreck; the bunker built, sinking, rubble).

Kills (the target dies, is wrecked, levelled or taken):

- `preview/gore_kill.gif`: the game's own `assets/generated/units/mbt.png + wrecks/mbt_wreck.png` at 12.6 m in front: tusked and thrown
- `preview/barrage_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 13.5 m in front: acid sacs land
- `preview/trample_kill.gif`: the game's own `assets/generated/units/rifleman.png` at 8.9 m in front: stamped flat
- `preview/quake_kill.gif`: the game's own `assets/generated/buildings/b_bunker_built.png + wrecks/rubble_2.png (game source, g71 branch)` at 15.0 m in front: caved in

## Known limits

- None known.

## Build

```
python3 tools/art/blight/blight_handoff.py frames behemoth
python3 tools/art/blight/blight_handoff.py render behemoth
python3 tools/art/blight/blight_handoff.py sheets behemoth
python3 tools/art/blight/blight_handoff.py previews behemoth
python3 tools/art/blight/blight_handoff.py doc behemoth
```

Renderer: `blight_render.gd` (Godot 4.7.2 under xvfb, sprite mode: transparent background, no MSAA, mask pass, fog pass).
