# MOTION12: g12_catalog (26 units)

Contract: `docs/g12/MOTION12_CONTRACT.md`. Generator: `tools/art/g12_catalog.gd` (`_anim12`, `_motion12`, `_spin12`).
Models: `tools/art/g12_catalog_models.gd` (`_gait12`, `_roll12`, `roll_c`, `_sl`, `_keys`, `_kick`, `_rock`, `_flash`).
The approved `idle` frame, the cell, the pivot and every old column are unchanged; the new frames are appended after
the old ones, and the hi-def sheet re-renders every new frame from the model at twice the size.

## How it is made

- **Walkers.** Every leg is posed by `CM._gait12(phase, duty, stride, lift, rest foot)`. In `move` it returns
  `_step`: planted for `duty` of the cycle, the foot running back in the body frame from +stride/2 to -stride/2,
  which is exactly body speed (the body travels stride / duty per cycle), then lifted on a half sine and swung
  forward. The same call appends `[phase, duty, stride, lift, offset]` to `CM.GLOG`; the generator reads that log
  from the facing-0 draw of each `move12` frame and writes `motion12.gait` from it (times the unit's drawn scale), so
  the data is the pose, not a copy of it. `move12_tile = 4 / stride_m`. The gait ignores `amp`: if a frame has to be
  redrawn smaller to stay in its cell, only the body sway shrinks, never the stride, so no foot slides. Legs are
  two-bone solves with the rest leg's bone lengths and bend side (`_leg`), feet are carried flat.
  - `turnstep12_l` / `_r` (4 frames each): the same `_step`, as an angle (`TURN12` = 0.4 rad a cycle) about the
    body centre; planted feet turn back under the body as it yaws over them, the lifted foot is carried round.
  - Four legs: lateral sequence (left hind, left fore, right hind, right fore, a quarter apart), duty 0.75, so three
    feet are down at every moment. The first wave's phases put the fore leg a quarter *before* its hind leg, which
    is the diagonal sequence; that was corrected.
  - Body load: bipeds lowest at double support and highest over the stance leg (inverted pendulum), rolling and
    shifting onto the stance side; quadrupeds dip and nose down as each fore foot takes the weight and shift away
    from the swinging side; the hexapod is lowest as each tripod lands.
- **Wheels.** `CM._roll12(spacing)` turns a wheel 2 pattern spacings over a 6-frame cycle or 3 over 8 (1/3 or 3/8 of
  a lug or tread mark a frame: under the half spacing at which a pattern starts to look as if it ran backward, and
  the cycle closes). `roll.deg_per_frame` and `move12_tile` follow from the radius: rolling without slipping.
  The hull rides its suspension (`_hull`) and each wheel its own arm travel, as before.
- **Tracks.** Juggernaut's links run by `_roll12(link pitch)`: 2 links per 6-frame cycle; the top run goes forward,
  the outer face back. `track.pitch_m` is the drawn link spacing.
- **Spinning parts.** A separate layer, `units/<id>_spin.png` / `_spin@2x.png`, 8 phases of one seamless loop (each
  part turns 360 / blades over the loop; counter-rotating pairs turn opposite ways). Each cell is the rest model
  drawn twice: once with every spinning part left out, once with only the parts drawn at that phase as motion-blurred
  blades (`CM._sl`: faint disc, dark blade with a lit leading edge, pale blur wedge trailing it). The pixels that
  differ are the part as seen in that facing, with what the body hides left out. Over empty background the layer is
  at least as opaque as the approved still rotor under it, so the still blades do not show through. `skip` lists
  frames where the layer is not drawn: `landed`, `parked` (the craft sits lower) and `bank_l` / `bank_r` (the
  picture is rotated in image space).
- **Recoil.** `fire12` is 4 frames for every armed unit, keyed (`_keys`): barrel travel 1.0 / 0.7 / 0.15 / 0,
  mount (hull, torso, knees) 0.6 / 1.0 / -0.35 / 0.04, so frame 1 is the shot with the flash and the barrel fully
  back, frame 2 the mount at its furthest with the smoke ring, frame 3 the return past level, frame 4 settled with
  the smoke gone. A recoil buffer does not overshoot, so the barrel runs home without passing battery; the hull
  does pass level. `kick12` is set per weapon (table below).

## Sources (searched for this wave)

- Quadruped walk: duty factor 0.6 to 0.8, three feet usually on the ground, lateral sequence most common in
  mammals; one lateral-sequence data set with a mean duty factor of 0.75. [UCSD CSE169 gait
  slides](https://cseweb.ucsd.edu/classes/wi17/cse169-a/slides/CSE169_13.pdf),
  [PLOS ONE figure](https://pmc.ncbi.nlm.nih.gov/articles/PMC4100729/figure/pone-0101758-g002),
  [Wikipedia: Gait](https://www.wikipedia.org/wiki/Gait).
- Recoil: a 120 mm tank gun's recoil stroke is taken as about half a metre; the recoil force lasts a few
  milliseconds and the buffer spreads the counter-recoil over ten to a hundred times longer, which is why the shot
  frame is a single frame and the return takes the rest of the set.
  [NDIA/DTIC recoil tutorial](https://ndia.dtic.mil/wp-content/uploads/2015/armament/MondayKathe_Tutorial.pdf),
  [Wikipedia: Recoil](https://en.wikipedia.com/wiki/Recoil), [Wikipedia: M256](https://en.Wikipedia.com/wiki/M256_tank_gun).
- Track pitch: real tanks run links of about 0.16 to 0.19 m (T-72 164 mm, Leopard 2 183 mm, M1 T156 194 mm).
  [AFV database: M1](https://afvdatabase.com/usa/m1abrams.html),
  [Tank Archives: Leopard tracks](https://www.tankarchives.com/2017/05/leopard-tracks.html). Juggernaut's drawn shoes
  are 0.41 m, twice that: at about 10 px per metre a 0.19 m link would be a 2 px stripe that merges into a solid run.
- Hexapod tripod gait, biped gait and the first-wave sources are listed in `docs/g12/anim12/catalog.md`.
- Rotor blur and wheel spokes: no search was left; the blur is general knowledge (a blade reads as a dark edge with a
  translucent wedge behind it), and the 1/3 to 3/8 spacing step comes from the sampling limit (a pattern stepped
  by half its spacing or more is read as turning backward, the wagon-wheel effect).

## Per unit

Read from the regenerated manifest. Gait phases are the start of each leg's swing (0..1), in the order the model poses the legs. Phantom and Watcher loop on 4 phases (their fans are a few pixels across; 8 phases were too alike to read). Every armed unit has 4 fire12 frames.

| Unit | Kinds | Motion data | move12_tile | kick12 | Recoil (fire12, 4 frames) |
|---|---|---|---|---|---|
| a_falcon | jet | jet: plumes only (no ground contact, no spinning part) | 1.5 | 0.015 | round ejected from the side bay and lit, smoke trail |
| a_lifeline | spin | spin layer: fan, 8 phases, hz idle 16 / move 20, skip ['landed', 'parked', 'bank_l', 'bank_r'] | 1.5 | unarmed | unarmed |
| a_outrider | spin | spin layer: rotor, 8 phases, hz idle 24 / move 32, skip ['bank_l', 'bank_r'] | 1.5 | 0.03 | slung gun recoils, airframe kicked and settling |
| a_overlord | spin | spin layer: rotor, 8 phases, hz idle 18 / move 22, skip ['landed', 'parked', 'bank_l', 'bank_r'] | 1.5 | 0.06 | side howitzer recoils inboard along its axis, autocannon kick, airframe rocks |
| a_packhorse | wheeled | wheel r 0.600 m, 20.0 deg/frame, pattern x6, 6 move frames | 3.183 | unarmed | unarmed |
| a_paladin | walker | 3 legs, duty 0.67, stride 0.45 m/cycle, lift 0.10 m, swing starts [0.67, 0.3367, 0.0033], 8 move frames | 8.933 | unarmed | unarmed |
| a_panthera | walker | 4 legs, duty 0.75, stride 0.80 m/cycle, lift 0.16 m, swing starts [0.25, 0.5, 0.75, 0.0], 8 move frames | 5.0 | 0.04 | pounce: body thrown forward and up, fore paws reaching, jaw open, lands back |
| a_rampart | wheeled | wheel r 0.300 m, 13.5 deg/frame, pattern x10, 8 move frames | 7.074 | 0.025 | machine gun recoils on its rail, light hull bucks and settles |
| a_stormwing | jet | jet: plumes only (no ground contact, no spinning part) | 1.5 | 0.015 | round ejected from the belly bay and lit, smoke trail |
| a_vanguard | walker | 2 legs, duty 0.60, stride 1.00 m/cycle, lift 0.16 m, swing starts [0.6, 0.1], 8 move frames | 4.0 | 0.02 | rifle kicks straight back into the shoulder, muzzle climb, shoulders rock back |
| m_arachnid | walker | 6 legs, duty 0.55, stride 2.55 m/cycle, lift 0.60 m, swing starts [0.55, 0.05, 0.55, 0.05, 0.55, 0.05], 8 move frames | 1.571 | 0.1 | heavy gun runs back 0.7 m, hull rocks back on its six legs and returns past level |
| m_dreadwing | jet | jet: plumes only (no ground contact, no spinning part) | 1.5 | 0.01 | inner store drops free; airframe lifts a little as it lets go |
| m_eclipse | spin | spin layer: fan, 8 phases, hz idle 16 / move 20, skip ['bank_l', 'bank_r'] | 1.5 | 0.02 | laser pods jolt back and return, no smoke |
| m_enforcer | walker | 2 legs, duty 0.60, stride 0.92 m/cycle, lift 0.16 m, swing starts [0.6, 0.1], 8 move frames | 4.364 | 0.02 | rifle driven into the shoulder with muzzle climb, shoulders rock back |
| m_goliath | walker | 2 legs, duty 0.62, stride 2.90 m/cycle, lift 0.60 m, swing starts [0.62, 0.12], 8 move frames | 1.378 | 0.09 | twin cannon run back one after the other, hull rocks back on its knees and drops, then settles |
| m_harrier | spin | spin layer: rotor, 8 phases, hz idle 18 / move 22, skip ['landed', 'parked', 'bank_l', 'bank_r'] | 1.5 | 0.04 | rocket pods flash and smoke, airframe kicked nose-up and settling |
| m_hornet | jet | jet: plumes only (no ground contact, no spinning part) | 1.5 | 0.015 | outer missile pushed clear and lit, airframe kick, smoke trail clears by frame 4 |
| m_jackal | wheeled | wheel r 0.435 m, 22.5 deg/frame, pattern x6, 8 move frames | 2.927 | 0.04 | twin cannon run back 0.28 m in the pod, hull thrown back on its swing arms, rebounds past level |
| m_juggernaut | tracked | link pitch 0.414 m, 2 links/cycle, 6 move frames | 4.828 | 0.14 | long gun runs back 0.8 m in the cradle, hull thrown back on its track units, rebounds, settles |
| m_mauler | walker | 4 legs, duty 0.75, stride 0.71 m/cycle, lift 0.17 m, swing starts [0.25, 0.75, 0.5, 0.0], 8 move frames | 5.639 | 0.05 | claw/ram lunge: body thrown forward, head down, fore feet reaching, back by frame 4 |
| m_phantom | spin | spin layer: fan, 4 phases, hz idle 16 / move 20, skip ['bank_l', 'bank_r'] | 1.5 | unarmed | unarmed |
| m_raptor | jet | jet: plumes only (no ground contact, no spinning part) | 1.5 | 0.015 | round ejected from the belly bay and lit, smoke trail, airframe settles |
| m_rover | wheeled | wheel r 0.720 m, 8.6 deg/frame, pattern x14, 6 move frames | 6.189 | 0.08 | heavy gun recoils 0.6 m in its sleeve, hull rocks back on the rover arms |
| m_salvor | wheeled | wheel r 0.750 m, 10.0 deg/frame, pattern x12, 6 move frames | 5.093 | unarmed | unarmed |
| m_stinger | spin | spin layer: rotor, 8 phases, hz idle 24 / move 32, skip ['bank_l', 'bank_r'] | 1.5 | 0.03 | belly rotary gun runs back on its gimbal, airframe noses up, flash then smoke ring |
| m_watcher | spin | spin layer: fan, 4 phases, hz idle 16 / move 20, skip ['bank_l', 'bank_r'] | 1.5 | unarmed | unarmed |

## Checks (after a fresh full regenerate)

```
MOTION12_CHECK group=g12_catalog units=26 ok=26 fail=0 walker=7 wheeled=5 tracked=1 spin=8 armed=20
ANIM12_CHECK group=g12_catalog units=26 ok=26 skip=0 unarmed=6 fail=0
HD12_CHECK group=g12_catalog units=26 ok=26 skip=0 upscaled=0 fail=0
```

Strips: `.plan/s12/strips/m_catalog/`. Looked at: Goliath, Mauler, Juggernaut, Jackal (motion); Stinger, Overlord,
Harrier (spin, with the approved still rotor beside the layer for comparison). The other units' strips were written
but not opened one by one.

## Not verified

- The runtime: whether it draws the spin layer, plays `turnstep12_*`, applies `kick12` and honours `skip`. Only the
  sheets, the manifest and the strips were checked.
- The layer is cut from the rest pose; frames where the body bobs or pitches (idle12, move12) move the still rotor
  under it by up to about a pixel.
- Jackal's tread marks are dark on a dark tyre at a 48 px cell; the roll is right in the data and the model, but it
  barely reads on the normal sheet; the @2x sheet was not looked at for it.
- Paladin is classed as a walker: the first wave's hop is now a three-legged walk (one stub foot swinging at a time),
  because a hop leaves every foot off the ground, which the contract forbids for walkers.
- Juggernaut's drawn link pitch (0.41 m) is about twice a real tank's; see Sources.
- Rotor blur and wheel-strobe limits are from general knowledge (no search left).
