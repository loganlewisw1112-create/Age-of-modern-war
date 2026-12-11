# Shrike (Machine, air): full animated sheets

Art only: nothing under `assets/`, no content JSON, no game code.

Design (owner-approved pilot look): a fast hit-and-run gunship about 6 m long, very fragile, built to hunt support units. Narrow
dagger fuselage with a steel nose spike, two forward-swept blade wings, two vectoring thruster pods (hinged drum, ram, nozzle
petals), a chin rotary cannon with six tapered barrels, canards, canted tail fins, an orange sensor slit. Every weapon edge
(wing blades, wing tips, canards, fins, barrels, intake spikes) is tapered to a point with a bright steel highlight. It flies 4 m
above the pivot; the soft ground shadow is baked into the same cell at the pivot. Same faction look as Gorilla Brute / Vault
Spider (gunmetal, orange sensors, cyan/amber accents, rams, HD bolt detail). Not the Harrier, Hornet, Raptor or Dreadwing.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_shrike_anim.gd` |
| Sheet generator (cells, merge, icon, contact, manifest) | `tools/art/g14_mach_shrike_sheet.gd` |
| GIF previews | `tools/art/g14_mach_shrike_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact sheet | `docs/g14/machine/shrike/` |
| GIFs | `docs/g14/machine/shrike/preview/` |

Build, from `game/`:

```
godot --headless --path . -s tools/art/g14_mach_shrike_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_shrike_preview.py docs/g14/machine/shrike
```

## Format

10 px per metre, 8 facing rows (row r = `V7.row_yaw(r)`), one cell size per set (cropped to the union of that set's frames) with
the pivot = ground point under the craft. `@2x` is rendered from the model at twice the size (`MM.HD = true`), not enlarged.
`_mask` marks the team panels (spine, hump, wing plates). Effects (flames, tracers, flashes, dust, smoke) are laid over or under the
outlined craft so the outline never edges them. Stand-in targets are generic (crate, slab, post).

## Sets

| Set | Kind | Frames | fps | Loop | What moves |
|---|---|---|---|---|---|
| hover | idle | 4 | 6 | yes | pods vectored down with flames, downwash dust ring, slight drift/bob/roll, wing flex |
| cruise | move | 8 | 12 | yes | pods back, wings level, flame flicker, heat shimmer behind nozzles, wingtip vapour, barrels turn |
| strafe | signature | 8 | 10 | no | banks in and dives, cannon tracers stitch ground hits across a row of targets, pulls up and away on full thrust |
| fire | attack | 4 | 12 | no | cannon burst from the hover: barrel spin, muzzle flash, casings, tracer 9 m to a slab that gets holed |
| evade_roll | defense | 6 | 10 | no | hard barrel roll about the long axis, pods vectoring, flares thrown out and falling with smoke trails |
| crash | death | 6 | 8 | no | hit, right wing severed and tumbling, fire, spiral, impact fireball, burnt-out wreck on its side with smoke |

## Fix pass (v2)

- evade_roll mask: added team panels on the belly (one each side of the keel) and one on each wing underside (real `dpoly` team decals in the model), so the roll cells carry team-mask pixels.
- crash: the severed wing now tumbles, falls and lands flat beside the wreck (frames 4-5, same spot), with a small dust puff on touchdown; it no longer vanishes.

