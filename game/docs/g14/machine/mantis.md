# Mantis: full animated sheets (G14 Machine unit)

Hybrid praying-mantis machine, about 5 m long: flies to reposition, lands to fire as a long-range armour-piercer,
vulnerable while landing and lifting off. Art only; nothing under `assets/`, no content JSON, no game code.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_mantis_anim.gd` |
| Sheet generator (cells, merge, manifest, contact) | `tools/art/g14_mach_mantis_sheet.gd` |
| GIF previews | `tools/art/g14_mach_mantis_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact | `docs/g14/machine/mantis/` |
| GIFs | `docs/g14/machine/mantis/preview/` |

Build (from `game/`, about 4 minutes, one Godot process):
```
godot --headless --path . -s tools/art/g14_mach_mantis_sheet.gd -- --cells --hk=1 --tmp=<dir>
godot ... --cells --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_mantis_preview.py
```

## Format
10 px per metre, 8 facings (row r = `V7.row_yaw(r)`), @2x rendered from the model (HD12), team mask per sheet.
Each set's cell is cropped to the union of its own frames. The craft is drawn at its altitude above the pivot with a
projected ground shadow and a soft ellipse at the pivot.

| Sheet | Frames | Kind | Cell | Pivot | Play | fps |
|---|---|---|---|---|---|---|
| `mantis_fly.png` | 8 | move | 94x96 | 38, 70 | loop | 12 |
| `mantis_land.png` | 6 | move | 168x110 | 84, 65 | once | 8 |
| `mantis_idle_landed.png` | 4 | idle | 79x57 | 38, 36 | loop | 5 |
| `mantis_deploy_snipe.png` | 6 | defense | 117x69 | 58, 40 | once | 7 |
| `mantis_fire.png` | 6 | attack | 206x123 | 101, 72 | once | 9 |
| `mantis_liftoff.png` | 6 | signature | 220x127 | 110, 69 | once | 8 |
| `mantis_death.png` | 6 | death | 156x104 | 78, 64 | once | 8 |

## What moves (mechanisms)
- Body: triangular head with two eye domes, long prothorax, thorax, segmented abdomen with spiked cerci.
- Two wing-rotors (one per side, staggered, counter-rotating): two-piece blades with a hinge; folded they swing aft and
  the outer half folds back over the inner. Blades taper to a point with a bright steel leading edge.
- Four landing legs on two-segment IK; tucked they trail aft under the body, on landing they reach and plant.
- Raptorial fore-limbs: femur with spikes, tibia a tapering blade ending in a needle point; folded in the prayer pose
  or planted as a bipod (IK to ground points, arc lift while moving).
- Rail lance on the spine slides forward (ext 0..1.85 m) with a ram; charge glow runs breech to muzzle; needle spear head.

| Set | Sequence |
|---|---|
| fly | rotors spun up, legs tucked, lance stowed, hover bob, downwash streaks |
| land | flare nose-up, legs reach, touchdown knee dip, rotors fold, dust ring |
| idle_landed | breathing, head sweep, sensor pulse, fore-limb sway |
| deploy_snipe | fore-limbs rise and stab, body lowers and splays, lance extends |
| fire | glow runs the rail, flash, hard recoil (body slides back on planted feet, lance rebounds), tracer leaves the cell fading out (no target in the cell), dust |
| liftoff | bipod pulls free, rotors unfold and spin, hop, climb with legs folding |
| death | shot down: a rotor blade snaps off, tumble, sprawl, smoke and fire, soot |

Previews: one GIF per set (facings 1 and 5), `turn_8_facings.gif`,
`showcase.gif`.

## Fix pass (v2)
- Team masks: explicit team panels on the three abdomen plate tops and two thorax shoulder strips (mantis_anim.gd `_body`); mask_check PASS, fly median 0.97%, idle_landed 1.84%.
- fire: target plate removed; tracer runs about 14.5 m and fades out to the cell edge; charge glow is now bright cyan/amber bands with halos stepping down the lance over frames 0-2.
- deploy_snipe frame 4: the two brown leg smears were replaced by small dust puffs at the planted fore-limb tips.
