# G12 slice 12: animation contract (ANIM12)

Owner note (2026-12-03): "all the units/vehicles in g12 need wayyy better more realistic animations for their
movements, shooting, agility, standing still, etc, reloading, everything".

Why the old frames read as fake: `move`, `track_1`, `walk_a`, `fire`, `recoil` are the whole picture tilted,
lifted or shifted by a pixel or two. Nothing on the machine moves. ANIM12 frames are drawn from the model with
its parts in a new position.

## Frame sets (per unit, in `vehicles[def].anim61`)

| Key | Frames | Plays | Must show |
|---|---|---|---|
| `idle12` | 3 or more, first is `idle` | loop, 4 per second, while standing | the machine is alive: engine shake, exhaust, antenna sway, sensor or turret scan, hover bob, a walker shifting weight |
| `move12` | 4 or more | loop, by distance travelled | track links and wheels turning, legs in a true gait with planted feet, rotors, flaps, thrust |
| `fire12` | 3 or more | once per shot, over `fire12_s` seconds (default 0.32) | flash, barrel or launcher recoil along its own axis, hull rocking on its suspension, recovery |
| `reload12` | 2 or more | once after the shot, over `reload12_s` seconds (default 0.7) | loader arm, breech, magazine or belt, launcher lid, capacitor or coolant vent |
| `turn_l12`, `turn_r12` | 1 each (ground units only) | while turning on the move | hull lean, steered wheels, inner track slowing. Aircraft keep `bank_l` / `bank_r` |

Optional numbers in `anim61`: `move12_tile` (cycles per 4 m tile, so feet and tracks do not slide; default 1.5),
`fire12_s`, `reload12_s`.

A unit with no weapon sets `"anim12_unarmed": true` in its entry and has no `fire12` / `reload12`.
A unit that cannot take the set says why in `"anim12_skip": "<reason>"`. Every skip is listed to the owner.

Frame budget by cell width, so sheets stay loadable:

| Cell width | idle12 | move12 | fire12 | reload12 |
|---|---|---|---|---|
| up to 70 px | 4 | 8 | 4 | 3 |
| 71 to 135 px | 3 | 6 | 3 | 3 |
| over 135 px | 3 | 4 | 3 | 2 |

These are the most frames a unit may add, counting `idle` itself in `idle12`.

## Rules for the art

1. New frames go **after** every existing column. Existing frame names, their order, the cell size (`fw`, `fh`)
   and the pivot do not change. The `idle` frame stays pixel-identical: the look of a unit at rest is approved.
2. Every new frame is drawn on every facing row, inside the cell, with its team mask.
3. Old frame sets (`track`, `move`, `recoil`, `bank_*`, `damaged`, `pulse`, `walk_*`) stay; older code still reads them.
4. Machine units keep their cyan light and red-orange eyes in every frame.
5. Generators stay deterministic: the same input writes the same bytes.
6. Each lane records, per unit, what moves in each set and which real mechanism it is modelled on, in
   `docs/g12/anim12/<lane>.md`.

## Check

`godot --headless --path . -s tools/art/anim12_check.gd -- --group=<group> --strip=<abs dir>`

It fails a unit when a set is missing, a frame is empty or cut off, a frame barely differs from the one before
it, the cell or pivot moved, or the idle frame changed. A lane is done when it prints `fail=0` and its strips
have been looked at.

## Runtime

`presentation/view/veh_anim61.gd` picks the frame. Order: fire sequence, reload sequence, turn (or bank),
movement cycle, idle loop. A unit with ANIM12 sets is drawn by the GDScript path, not the native kernel.
