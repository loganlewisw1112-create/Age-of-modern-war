# Grinder (Machine, underground): full animated sheets

G14 Machine squad run, unit `grinder`. Art only: nothing under `assets/`, no content JSON, no game code.

Design (owner-approved): a one-shot burrowing explosive crawler, about 1.8 m long (true scale, 18 px at 1x; the detail is
in the @2x). It crawls under its target and detonates (big damage, can break a heavy walker's leg; it cripples, it does
not kill outright). An EMP disarms it. A low armoured tick / beetle body on six short clawed legs; a cutter drum across
the front made of three saw discs with sharp hooked teeth that visibly turn; a charge canister (ochre, on telescoping
rams) on its back ringed with eight arming lights (dark = safe, amber = arming, hot white = about to blast); one orange
sensor eye on a raised turret. Same faction look as the Gorilla Brute / Vault Spider (gunmetal plates, cyan seams, amber
accents, hydraulic rams, HD bolt detail). Not the Drillfang (no tail, no claws) and not a Sapper.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_grinder_anim.gd` |
| Sheet generator (cells, merge, icon, contact, manifest) | `tools/art/g14_mach_grinder_sheet.gd` |
| GIF previews | `tools/art/g14_mach_grinder_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact sheet | `docs/g14/machine/grinder/` |
| GIFs | `docs/g14/machine/grinder/preview/` |

Build, from `game/` (one Godot process at a time):

```
godot --headless --path . -s tools/art/g14_mach_grinder_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_grinder_preview.py docs/g14/machine/grinder
```

## Format

10 px per metre, 8 facing rows (row r = `V7.row_yaw(r)`), one cell size per set (cropped to the union of that set's frames,
all facings) with the pivot under the body. `@2x` is rendered from the model at twice the size (`MM.HD = true`), not
enlarged. `_mask` marks the team panels (none on `tunnel`, the blast frames of `detonate`, and the wreck frame of `death`,
where the machine is hidden, gone or burnt out). Ground effects (dirt, dust, sparks, smoke, rings) are laid over / under
the outlined machine so the outline never edges them. Anything below the ground plane is cut off (burrow).

Previews: the Grinder is under 3 m, so the GIF panels are enlarged by an integer nearest-neighbour factor over the @2x art
(x3, x2 for the huge `detonate` cell); the zoom is printed in each panel label and the soldier scale figure is enlarged
the same, standing to the right of the whole animation so it never overlaps the stand-in target or the blast.

## Sets

| Set | Kind | Frames | fps | Loop | What moves |
|---|---|---|---|---|---|
| idle | idle | 4 | 6 | yes | lights dark, cutter drum ticks over by part-teeth steps, body breathes, sensor pulses |
| crawl | move | 8 | 14 | yes | fast low scuttle, tripod gait with a wide stride, drum spinning (blur), dust kicked up behind |
| burrow | move | 6 | 10 | no | drum bites in, body noses down (-6 to -62 deg) and follows it into the hole, legs tuck, dirt sprays, spoil ring and dust |
| tunnel | move | 4 | 8 | yes | only a small travelling dirt ripple with a head mound and crack line (machine hidden) |
| arm | attack | 6 | 8 | no | canister rises 0.3 m on its mount rams, eight lights run amber then hot white, body hunkers low, halo and sparks |
| detonate | signature | 8 | 10 | no | ground swells under a raised steel foot pad (generic stand-in leg post), it bursts up, flash, fireball, shockwave ring, debris, crater; the post snaps at the knee joint and leans |
| emp_disarmed | defense | 6 | 8 | no | cyan arcs crawl over it, lights flicker and die, legs fold under, canister drops back, eye dark, inert with a wisp of smoke |
| death | death | 6 | 8 | no | shot before it arrives: small burst, canister knocked loose (never fires), scrap, smoke, burnt-out wreck; no big blast |

Weapon edges: every cutter tooth is a thin triangular prism drawn to a point with a bright leading edge line; clawed feet
and the snapped joint stubs are four-sided cones to a point with a bright edge.

## Fix pass (2026-12-10)
- Fix 1: team panels added on the model (aft and fore shell-top plates, a stripe on each flank, four segments on the canister cap), tagged team; detonate now draws the Grinder in frames 0-3 (frame 3 inside the fireball, which sits behind it). mask_check PASS on every set.
- Fix 2: detonate leg post: upper segment shears at the knee (offset about 0.4 m), folds over to about 45-55 degrees by frames 6-7, big ragged shards on the cut, hoses hanging from both halves, foot pad stays planted and tilts (0.2 rad); post still stands.

## Fix pass r2 (2026-12-10)
- Fix 1 (detonate): the upper leg segment (with its top block) now breaks off at the knee and falls: frame 5 at about 60 degrees above the stump, frame 6 landing with a dust puff (about 83 degrees, almost flat), frame 7 lying flat on the ground about 3 m beside the stump. The lower stump with the tilted foot pad stays standing with torn metal, hanging hoses and sparks.
