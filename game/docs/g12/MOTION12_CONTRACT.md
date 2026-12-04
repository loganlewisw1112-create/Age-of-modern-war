# G12 slice 12, third wave: real motion (MOTION12)

Owner note (2026-12-03): "the mechs need to all move like a real mech would (as a quad legged mech would using
realistic physics and true walking animation + all propellors need to spin + all borers need to spin (the bore
part) speeds uup when digging in ground + wheels need to actually spin/ground vehicles more realistic movement
animations + all unit more realistic recoil/handling".

Where the first two waves fall short of that: the big mechs walk on 4 frames, rotors are a still disc, cutter heads
turn only in three bore frames, and a shot is 3 frames. This contract adds to `ANIM12_CONTRACT.md` and
`HD12_CONTRACT.md`; everything there still holds (cell, pivot, the approved `idle` frame, old columns in place,
hi-def sheet for every frame).

Every vehicle entry gains `anim61.motion12 = {"kinds": [...]}` naming what it is, from: `walker`, `wheeled`,
`tracked`, `spin` (rotor, propeller, fan, cutter head, drill), `jet`, `hover`, `static`. A borer is
`["tracked", "spin"]`; a helicopter `["spin"]`; a wheeled gun truck `["wheeled"]`. The data below sits in
`motion12` too.

## 1. Walkers: a true gait

- `move12` has 8 frames or more (12 allowed), one full gait cycle, whatever the cell size.
- The gait is built from physics, not from poses that look busy:
  - Four legs: a lateral-sequence walk (left hind, left fore, right hind, right fore), each foot on the ground for
    at least 60 % of the cycle, so three feet carry the machine at every moment. Six or eight legs: alternating
    tripod or a wave. Two legs: contact, down, passing, up for each side, never both feet off the ground.
  - A planted foot stays where it is on the ground while the body travels over it (it moves back in the body
    frame at exactly body speed), then lifts, swings forward and plants. No sliding.
  - Legs are jointed with fixed segment lengths (two-bone solve), knees and hocks bend the right way, the foot
    stays flat while planted.
  - The body shows the load: it sinks as weight comes onto a leg and rises at mid-stance, rolls toward the side
    carrying it, pitches a little with each fore-foot plant; heavy machines move slowly with small amplitudes,
    light ones quicker. Arms, guns, antennas and hoses lag the body.
- `move12_tile` (cycles per 4 m tile) matches the stride, so the walk does not slide in the game.
- Data: `"gait": {"legs": n, "duty": 0..1, "stride_m": metres the body travels per cycle, "phase": [per-leg start
  of swing, 0..1], "feet_x": [[metres along travel, per leg] per frame], "feet_z": [[lift in metres, per leg] per
  frame]}`, written by the generator from the same function that poses the legs.
- Turning on the spot: `turnstep12_l` and `turnstep12_r` (4 frames or more each) show the feet stepping round.
  The single `turn_l12` / `turn_r12` frames stay.

## 2. Wheels and tracks

- `move12` has 6 frames or more.
- Wheels carry something that can be seen to turn (lugs, spokes, hub bolts, a valve, mud) and turn by the distance
  travelled: rolling without slipping. Data: `"roll": {"wheel_r_m": r, "deg_per_frame": d, "sym": s}` (`sym` = how
  many times the wheel looks the same in one turn; the cycle of frames must end where it began).
- Tracks: the links advance by the distance travelled, the sprocket and road wheels turn with them, the upper
  run sags and ripples. Data: `"track": {"pitch_m": link pitch}`; one cycle moves a whole number of links.
- The hull rides on its suspension through the cycle (bounce, a little pitch and roll), antennas whip, loads shift.

## 3. Spinning parts: rotors, propellers, fans, cutter heads

A spinning part turns all the time, at its own speed, whatever the body is doing. So it is a separate layer.

- Sheet `units/<id>_spin.png`, with `units/<id>_spin@2x.png` when the unit has a hi-def sheet. Same cell, pivot
  and facing rows as the unit sheet. `n` columns, 4 or more, are phases of one seamless loop (a part with `b`
  blades or `b`-fold symmetry turns 360 / b degrees over the loop).
- A cell holds only the spinning part as seen in that facing, with the parts of it hidden by the body left out.
  Rotors and propellers: blades drawn as motion-blurred streaks over a faint disc. Cutter heads: the face with its
  teeth, discs, spokes and openings turning.
- The body sheet keeps what it has (the approved pictures do not change). The layer is drawn over the body.
- Sprite entry: `"spin12": {"file", "hd_file", "n", "part": "rotor" | "prop" | "fan" | "cutter", "hz": {"idle":
  a, "move": b, "work": c}, "ramp_s": seconds to change speed, "skip": [frame names with no layer, such as
  "landed", "parked"]}`. `hz` is phases per second. Rotors: 16 or more whenever airborne. Cutter heads: turning
  slowly at rest, faster when driving, fastest when boring (`work`), and spooling up over `ramp_s`.
- Picture-only units get the layer too: it is drawn on top of the approved picture, which stays as it is.

## 4. Recoil

- `fire12` has 4 frames or more: the shot (flash, barrel or weapon at full recoil travel), the mount at its
  furthest (hull rocked back on its suspension, a mech's torso and knees taking it, a soldier's shoulder), the
  return with a small overshoot, settled. Travel is sized to the weapon: a tank gun runs back about a third of a
  metre and rocks the hull; an autocannon shudders; a machine gun shakes.
- `anim61.kick12` = how far the whole unit is knocked back by one shot, in metres (0.01 to 0.6). The runtime
  moves the sprite that far against the line of fire and lets it spring back.
- Foot soldiers keep their fixed frame list; their recoil is the runtime kick plus muzzle climb.

## 5. Runtime (handling)

- Spin layer: drawn over the body at a phase that advances at `hz` for the unit's state, easing between speeds
  over `ramp_s`; works for hi-def and normal sheets; not drawn for frames in `skip`.
- Borers: `work` speed while boring, on the surface and in the under-floor view.
- Recoil kick for every armed unit, vehicles and soldiers: a damped spring, sized by `kick12` or by weapon class.
- Walkers: `turnstep12_*` played while the unit turns without travelling.
- Ground vehicles settle on their suspension when they stop and start (one damped bob, a pixel or less).
- All of it deterministic per unit and time, and never written to the simulation.

## Check

`godot --headless --path . -s tools/art/anim12_check.gd -- --group=<group> --motion [--strip=<abs dir>]`
prints `MOTION12_CHECK group=<g> units=N ok=N fail=N walker=a wheeled=b tracked=c spin=d armed=e`.

It fails a unit when `motion12.kinds` is missing; a walker has fewer than 8 move frames, a foot that slides, too
few feet on the ground or a stride that does not match `move12_tile`; a wheel does not roll by the distance
travelled or its cycle does not close; a track cycle is not a whole number of links; a spinning part has no layer,
too few phases, phases that do not differ, or speeds out of order; an armed unit has fewer than 4 fire frames, no
`kick12`, or a last fire frame that has not settled. A lane is done when this prints `fail=0`, the ANIM12 and HD12
checks of the group still print `fail=0`, and the strips have been looked at.
