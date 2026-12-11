# Borer (Machine, underground): full animated sheets

G14 Machine squad run. Art only: nothing under `assets/`, no content JSON, no game code.

Design (owner-approved): a tunnelling infiltrator and transport, about 7 m long. It tunnels through UNDERSTRIKE (the
game's underground bunker system), surfaces behind enemy lines and drops Skitters (tiny Machine crawlers) or a Relay. It
can also burrow into an Understrike bunker, drop Skitters inside, then rush back to its base. It cannot attack while
burrowed. Look: a tunnel-boring machine crossed with an armoured worm. A big rotating cutter head leads (six spokes, disc
cutters, tapered tungsten picks and rim gauge picks, each with a bright steel edge and a white tip), three armoured body
segments joined by bellows joints (hydraulic rams across each joint), six short gripper legs per side (three tapered
claws on every foot), side cargo hatches that fold down into ramps, orange sensor pods set behind the cutter head, and
two spoil chutes at the rear. Same faction look as the Gorilla Brute and Vault Spider; it shares nothing with the
Drillfang scorpion or the existing Burrower.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_borer_anim.gd` |
| Sheet generator (cells, merge, icon, contact, manifest) | `tools/art/g14_mach_borer_sheet.gd` |
| GIF previews | `tools/art/g14_mach_borer_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact sheet | `docs/g14/machine/borer/` |
| GIFs | `docs/g14/machine/borer/preview/` |

Build, from `game/`:

```
godot --headless --path . -s tools/art/g14_mach_borer_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_borer_preview.py docs/g14/machine/borer
```

## Format

10 px per metre, 8 facing rows (row r = `V7.row_yaw(r)`), one cell per set (cropped to the union of that set's own frames
plus a small pad) with the pivot at the ground point under the body middle. `@2x` is rendered from the model at twice the
size (`MM.HD = true`), not enlarged. `_mask` marks the team panels (none on `tunnel`, `surface_0` and the wreck frame).
Anything below the ground plane is cut off (burrow, surface). The three segments are three posed frames chained at the
bellows joints, either as a straight line with joint bends (idle, move, unload, death) or following a curved axis path
(`dive` for burrow, `rise` for surface), so the body follows the head segment by segment.

## Sets

| Set | Kind | Frames | fps | Loop | What moves |
|---|---|---|---|---|---|
| idle | idle | 4 | 6 | yes | cutter head ticks over, segments flex at the bellows, sensors pulse |
| move | move | 8 | 12 | yes | surface crawl: leg ripple travels along the body (each leg a phase behind the one ahead), segments snake, cutter turns slowly |
| burrow | move | 8 | 10 | no | head drops, cutter bites at the hole in a spoil spray, body follows segment by segment, legs fold, rear chutes throw dirt until the tail goes under |
| tunnel | move | 4 | 8 | yes | only a broad travelling dirt ridge with flank mounds, a head mound and cracks (machine hidden) |
| surface | move | 6 | 10 | no | ground swells and cracks, the cutter bursts out nose first in a debris spray, the body arcs out, lands level in a dust ring |
| unload | attack | 6 | 10 | no | side hatches fold down into ramps, six Skitters (six legs, one orange eye each) run down and fan out |
| bunker_breach | signature | 8 | 8 | no | cutter bores through a generic reinforced-concrete slab (hazard stripe), the slab cracks and breaks through, chunks fly, Skitters run in through the hole, the Borer backs out |
| retreat | defense | 6 | 10 | no | hatches slam shut (sparks), it reverses fast throwing dirt and dips its head to dive |
| death | death | 6 | 8 | no | hit and sparks, bellows tear and the three segments split apart, hatches burst open, fire and smoke, burnt-out wreck |

Stand-in targets are generic (the bunker slab). The slab is built from faces with a jagged hole of growing radius so the
cutter really passes through it from every facing.

## Fix pass (ORCH 2026-12-10)

- Fix 1, masks: the post-hoc `team_panels` pass (picked up-facing faces after clipping, often none) is removed; each body segment now carries two real tagged team panels (`M.dpoly(..., team=true)`) on its top plate flanks. mask_check PASS on all sets (`evidence/borer/mask_fix.log`); idle and move median 2.1%.
- Fix 2, bunker_breach: stand-in is now an open-topped low concrete box (roof broken away) with a lighter-dark interior floor behind the breach; crawlers drawn 2x size with three eye pixels (look as in `unload`) walk the ramp, pass the hole and spread over the floor. Beats: 4 cutter through, 5 hatch half open and first crawler leaves, 6 hatch full and crawlers cross the breach, 7 Borer backs out with crawlers inside.
- Fix 3, retreat: pitch now 0/0/-1/-3/-7/-12 deg with the body sinking (pz to -0.9), so it reverses flat and tips nose-down into the dive instead of rearing.
- Fix r2, bunker_breach backs out: nose x = 3.5 + px; px for frames 5/6/7 is now 2.6 / 2.0 / -0.6 (was 1.45 / 1.45 / 0.2), so f5 holds the cutter in the breach, f6 pulls back with the cutter about half out of the wall, f7 has it fully out and about 2.5 m clear of the wall face (5.4 m), with dirt puffs at the tracks while the crawlers stay on the floor inside. Everything re-rendered (1x, @2x, masks, icon, contact, GIFs); verify and mask_check PASS (`evidence/borer/verify_fix2.log`, `mask_fix2.log`).
