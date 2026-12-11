# Skitters (Machine, ground): full animated sheets

G14 Machine squad unit. Art only: nothing under `assets/`, no content JSON, no game code.

Design: a pack of six cheap crawlers drawn as one group (pack footprint about 5 m, each crawler about 1.2 m). Each
crawler has a flat wedge body with segmented plates, six needle legs (hip drum, knee drum, shin tapered to a point with
a bright steel tip, a ram per leg), two curved mandible cutters (hinge, thick base, blade tapered to a point with
three teeth and a bright steel edge) and one orange eye. Same faction look as the Gorilla Brute and Vault Spider.
They rebuild from wrecks near a Relay; an EMP wipes a whole pack.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_skitters_anim.gd` |
| Sheet generator (cells, merge, icon, contact, manifest) | `tools/art/g14_mach_skitters_sheet.gd` |
| GIF previews | `tools/art/g14_mach_skitters_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact sheet | `docs/g14/machine/skitters/` |
| GIFs | `docs/g14/machine/skitters/preview/` |

Build, from `game/`:

```
godot --headless --path . -s tools/art/g14_mach_skitters_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_skitters_preview.py docs/g14/machine/skitters
```

## Format

10 px per metre, 8 facing rows (row r = `V7.row_yaw(r)`), one cell per set cropped to the union of that set's frames,
pivot at the pack centre on the ground. `@2x` is rendered from the model at twice the size (`MM.HD = true`). `_mask`
marks a team panel on every crawler's rear plate (not on the last EMP frame). Because the unit is small, the GIF
panels are enlarged by an integer nearest-neighbour zoom of x2 over the @2x sheet (x4 vs 1x); the zoom is printed in
each panel label. The stand-in target is a generic steel post.

## Sets

| Set | Kind | Frames | fps | Loop | What moves |
|---|---|---|---|---|---|
| idle | idle | 4 | 6 | yes | crawlers twitch and turn, mandibles click, single legs flick, sensors pulse |
| scuttle | move | 8 | 14 | yes | fast tripod gait with blur streaks, the pack order shifts, dust behind |
| leap_bite | attack | 6 | 10 | no | coil, leap at the post, mandibles wide, bite with sparks and bite marks, hold, drop back |
| rebuild | signature | 6 | 6 | no | scrap pieces on the ground pull together under a cyan shimmer; two crawlers re-form and stand while four wait |
| scatter | defense | 4 | 8 | no | the pack crouches, bursts apart in a hop and lands in a wide spread |
| emp_death | death | 6 | 8 | no | cyan arcs jump between the crawlers, they jerk, drop, legs curl up, smoke |

## Fix pass (2026-12-10)

- leap_bite: crawlers now bite the post at six different heights (0.45 to 1.95 m on a 2.5 m post) and angles, bodies angled out from the post; bite sparks are small, one burst per bite point, not over the clump. Sheet cell is now 117x82.
- Contact sheet: every sprite (Brute, Spider and all Skitters sets) is placed by its pivot on one shared ground baseline per row.
