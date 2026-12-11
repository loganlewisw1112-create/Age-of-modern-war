# Warbeast: top-tier Machine ground unit (G14 Machine units)

Art only: nothing is written under `assets/`, no unit definition and no game code. Owner-approved design, 2026-12-10.

**Warbeast** is a tall four-legged machine beast, about 10.5 m from tail weight to horn tip and about 6.4 m to the top of
the spine fins. Legs stand under the body like a bull or rhino. An all-rounder: tramples infantry (charge), gores
vehicles (gore), claws buildings (claw), braces to defend. Heavy armoured head carried low on a ram-driven neck pivot
with a forward ram horn and two side tusks, humped armoured back with vents, a spine of swept fins and flaring side
plates, front feet with three long rending talons, hind legs with big drive rams, a short armoured counterweight tail,
orange sensor eyes under a brow plate. It shares nothing with the Harrower (low crab, claw-arms) or the Gorilla Brute (ape).

Owner note applied: every weapon edge (horn, tusks, talons, dewclaws, heel and toe spikes, brow spikes, tail spike, fin
edges, flare plate edges) is a real tapered point or edge (chain of cones to radius 0) with a bright steel edge line and a white tip pixel.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_warbeast_anim.gd` |
| Sheet generator (cells, merge, manifest, icon, contact) | `tools/art/g14_mach_warbeast_sheet.gd` |
| Looping previews (Pillow only) | `tools/art/g14_mach_warbeast_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact sheet | `docs/g14/machine/warbeast/` |
| GIF previews | `docs/g14/machine/warbeast/preview/` |

Build (from `game/`, about 7 minutes, one Godot process at a time):

```
godot --headless --path . -s tools/art/g14_mach_warbeast_sheet.gd -- --cells --hk=1 --tmp=<dir>
godot --headless --path . -s tools/art/g14_mach_warbeast_sheet.gd -- --cells --hk=2 --tmp=<dir>
godot --headless --path . -s tools/art/g14_mach_warbeast_sheet.gd -- --merge --tmp=<dir>
python3 tools/art/g14_mach_warbeast_preview.py docs/g14/machine/warbeast
python3 /home/claude/mach14/verify_unit.py warbeast
```

## Format

- True scale 10 px per metre; the 1.8 m soldier is 18 px. 8 facings, row r = `V7.row_yaw(r)`.
- Each set's cell is cropped to the union of its own frames plus a 3 px pad (sizes and pivots in the manifest).
- `@2x` sheets are the model rebuilt at twice the size with HD12 detail, not enlarged. Team masks per set (`_mask.png`
  1x size, `_mask@2x.png`): team panels on the flank panels, hump saddle, haunch, alternate flare plates and tail weight.
- Soft ground shadow baked in. Effects (sparks, flash, dust, clods, chunks, smoke, fire, steam) are drawn in the cell, beside or behind the body.
- Stand-ins are generic: sandbag wall with crates, steel hull block, concrete wall slab. No Human unit, no people.

## Sets

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 6 | yes | breathing sway, head scans side to side, plates and tail twitch, exhaust steam |
| walk | move | 8 | 10 | yes | heavy four-beat walk (hind-left, fore-left, hind-right, fore-right), hull bob and roll |
| charge | signature | 8 | 10 | no | gallop, head down, whole beast advances ~4 m; dust bank and clods thrown; smashes a sandbag wall and crates (impact frame 4), pieces scatter and tumble |
| gore | attack | 6 | 10 | no | ready, head rears, head drops and body lunges, horn strikes the hull block (sparks), horn drives up and lifts it, hold |
| claw | attack | 6 | 10 | no | crouch, rears onto hind legs, apex with talons cocked, both front talons rake the slab (gouges, chunks), drop back |
| brace | defense | 4 | 6 | yes | four legs planted wide, head drops (brow and horn forward), back plates flare, eyes hot, deflected spark |
| death | death | 6 | 8 | no | hit and flash, legs buckle, rolls, falls on its side, fire and smoke, burnt wreck |

## Mechanisms modelled

- Neck pivot drum with hinge pin and four hydraulic rams from the hump to the head that follow the head pitch; hose runs along the neck.
- Shoulder and hip drums with hinge pins; two-bone IK legs (elbow back on the fore legs, stifle forward on the hind legs), knee hinges, hoses, rams; hind legs carry two big drive rams each.
- Dorsal plates hinged along the spine, flaring by up to ~1.2 rad; tail in three hinged segments with a tapered counterweight.

## Known limits

- Facings 1 and 5 hide the claw gouges (slab face points away from facing 1; the body covers the paws on facing 5); the 8-facing sheet shows them from the side facings.
- The charge advances the beast across the cell (shift up to 1.9 m plus lunge); a game that moves the unit itself should play it with the shift in mind.

## Fix pass (2026-12-10)

- gore: the stand-in target is now a plain generic steel block (welded box, four lifting lugs, hazard band on the front face, no hatch, skirts, turret, tracks or barrel). Gore set (1x, @2x, mask), merge, contact sheet and all GIFs re-rendered; nothing else changed.
