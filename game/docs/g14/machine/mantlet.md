# Mantlet: full animated sheets (G14 Machine unit)

Art only: nothing under `assets/`, no unit definition, no game code. Owner-approved pilot look (Harrower, Drillfang).

## Design
Slow, wide medium unit about 5 m long (carrier plus wall foot). Heavy six-legged carrier, a curved siege wall of five
layered plates (6 m wide, 3.5 m tall: skirt, main plate, two applique plates, knife-edged crest with vision slits and
sensors), a row of tapered ram spikes along the bottom edge, two folding wing panels (wall 10 m wide when locked out),
two heavy rams behind the wall, two rear spades on arms with pointed blades. Every edge (spikes, blades, crest ridge,
wing horns, hinge finials) is a tapered point or knife edge with a bright steel highlight.

## Sets (all 8 facings, 10 px per metre, @2x rendered from the model, team masks)
| Set | Kind | Frames | fps | What moves |
|---|---|---|---|---|
| idle | idle | 4 | 6 | breathing, wall sway, sensor pulse |
| move | move | 8 | 8 | slow tripod gait, wall lags the body, dust behind |
| wall_deploy | signature | 6 | 8 | spades drop, wings unlatch, swing out and lock, dust, lock flashes |
| block | defense | 6 | 10 | braced, impacts spark across wall, panels flex back, holds |
| bash | attack | 6 | 10 | rams fire the wall into a generic slab, crack, recover |
| death | death | 6 | 8 | rams fail, wall falls forward, carrier slumps, smoke, soot |

## Files
`tools/art/g14_mach_mantlet_anim.gd` (model and poses), `..._sheet.gd` (cells, merge, manifest, contact),
`..._preview.py` (GIFs); output in `docs/g14/machine/mantlet/` (sheets, @2x, masks, icon, manifest, contact, `preview/`).

## Build (from `game/`, one Godot process at a time)
```
godot --headless --path . -s tools/art/g14_mach_mantlet_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_mantlet_preview.py docs/g14/machine/mantlet
```
Check: `python3 /home/claude/mach14/verify_unit.py mantlet`.

## Fix pass (v2)
- Team masks: real team panels on the front face of each wall plate's lower applique, on the carrier's top deck beside the vents and on the front yoke top; the old "two largest top faces" pick (empty on idle/move) is kept but no longer relied on. mask_check PASS: idle 4.42%, move 4.37% median, every set at 48/48 or 32/32 or 64/64 cells with mask.
- bash rams: four hydraulic rams, banded cylinders fixed on the front yoke top with chrome rods running forward to the back of the wall; the wall now travels 1.4 m forward in frames 2-3 (rods visibly extend), holds, then retracts in frames 4-5. Stand-in slab moved 0.55 m forward to match.
- block: struck plates dip back about 3 px at 1x (flex x2.6) and spring forward past rest on the following frame.
- mantlet-r2 rear spades: the cone prongs are now spades: a short arm ending in a flat plate blade (narrower at the arm, wider at a sharp bright bottom edge). Folded up against the rear of the carrier (arm upright, blade hanging beside it) in idle, move, bash, block; wall_deploy drops them (arm slants down/back, blade near vertical, edge in the ground, frames 0-5 of the spade angle). No backward-pointing cones. Everything re-rendered (1x, @2x, masks, icon, contact, GIFs).
