# Drillfang (Machine, underground): full animated sheets

Pilot unit of the G14 Machine squad run. Art only: nothing under `assets/`, no content JSON, no game code.

Design (owner-approved): a scorpion machine about 4.5 m long. Six legs (tripod gait), a low armoured segmented body,
two front pincer claws with hinge pins and rams, a five-link tail that arches over the back (a ram per link, hinge pin
per joint) ending in a spinning fluted drill. Same faction look as the Gorilla Brute and Vault Spider (gunmetal plates,
orange eye sensors, cyan/amber accents, hydraulic rams, HD bolt detail) but compact and low with a heavy tail.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_drillfang_anim.gd` |
| Sheet generator (cells, merge, icon, contact, manifest) | `tools/art/g14_mach_drillfang_sheet.gd` |
| GIF previews | `tools/art/g14_mach_drillfang_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact sheet | `docs/g14/machine/drillfang/` |
| GIFs | `docs/g14/machine/drillfang/preview/` |

Build, from `game/`:

```
godot --headless --path . -s tools/art/g14_mach_drillfang_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_drillfang_preview.py docs/g14/machine/drillfang
```

## Format

10 px per metre, 8 facing rows (row r = `V7.row_yaw(r)`), one cell size per set with the pivot under the body. `@2x` is
rendered from the model at twice the size (`MM.HD = true`), not enlarged. `_mask` marks the team panels (none on
`tunnel`, `surface_0` and the wreck frame, where the machine is hidden or burnt out). Ground effects (dirt, dust, sparks, smoke) are
laid over / under the outlined machine so the outline never edges them. Anything below the ground plane is cut off
(burrow, surface).

## Sets

| Set | Kind | Frames | fps | Loop | What moves |
|---|---|---|---|---|---|
| idle | idle | 4 | 6 | yes | body breathes, tail tip sways, jaws work, drill turns slowly, sensors pulse |
| walk | move | 8 | 12 | yes | tripod gait (R front+rear with L middle, then the other three), body bob and roll, tail counter-sway |
| burrow | move | 8 | 10 | no | tail curls forward so the drill leads, legs tuck, body noses down into a hole with dirt spray and a rim of spoil |
| tunnel | move | 4 | 8 | yes | only a travelling dirt ridge, a head mound, cracks and dust (machine hidden) |
| surface | signature | 6 | 10 | no | ground swells and cracks, the machine bursts up nose-high in a debris spray, hops clear, lands in a dust ring |
| tail_strike | attack | 6 | 12 | no | wind-up, tail telescopes forward and lunges, drill spins and throws sparks and dirt, recovery |
| claw_pin | attack | 6 | 10 | no | claws reach for the stand-in crate, jaws close on it at the hinge pins, crate is squeezed |
| tail_guard | defense | 4 | 8 | no | tail curls forward over the body like a shield, claws rise and close, cyan gleams on the tail plates |
| death | death | 6 | 8 | no | hit and sparks, legs buckle, tail slumps, claws drop, fire and smoke, burnt-out wreck |

Drill flutes are drawn as three helical groove / ridge lines whose phase advances every frame (`spin`), plus a motion-blur
disc when the drill runs fast.

## Fix pass (ORCH, 2026-12-10)

- Fix 1, surface frames 2-5: the dust ball over the hull is gone; debris is thinner and lower, and the dust is small broken puffs beside and behind the body, drawn under it. The first burst frame keeps the original burst.
- Fix 2, tail_strike: the strike tail is flatter and telescopes further (new LUNGE pose, te 2.0), so the drill tip reaches about 1.5 m past the claws and dips toward the ground; wind-up frames 0-2 and recoil frame 5 are kept.
- Fix 3, contact sheet: every sprite (and the Brute and Spider references) is placed by its pivot, so each facing row has one ground baseline.

## Pincer fix (ORCH, second pass)
- Pincers: the two front claw jaws are no longer rectangular blocks. Each jaw (fixed and moving) is a lofted blade tapering to a hooked point, with three pointed serration teeth on its inner edge and a steel highlight along the edge and spine (`_jaw` in `g14_mach_drillfang_anim.gd`). Blade colour is a gunmetal one step lighter than the body plates. Hinge pins, rams, arm proportions, poses and frame counts are unchanged. Before/after close-up: `evidence/drillfang/pincers_before_after.png`.

- Fix pass 3 (burrow): the kit `_leg` foot-pad box sits at fixed world z 0, so the six foot pads stayed on the ground as black blocks after the body sank. The pad is now drawn in `_legs` at the foot's own height, so it is cut by the ground clip with the leg. Everything re-rendered (1x, @2x, masks, icon, contact sheet, GIFs).
