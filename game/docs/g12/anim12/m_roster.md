# MOTION12, lane `m_roster` (art group `g12_roster`, the 18 vehicles)

Contract: `docs/g12/MOTION12_CONTRACT.md`. Generator `tools/art/g12_roster.gd` (`RIG`, `MOTION`, `FIRE12`, `_plan`,
`_motion12`, `_spin_img`); models `tools/art/g12_roster_models_veh.gd` (`GAIT12`, `gait12`, `_foot12`, `_body12`,
`_lag12`, `gait12_data`, `_spin12`, and the pose keys `spin` / `spin_off`). An empty pose still draws the approved
model, so `idle` and every old column are unchanged; the 13 foot soldiers are not touched (their files were hashed
before and after the regenerate: see the end).

## How each kind of motion is built

**Walkers.** One function, `RV.gait12(t, swing start, duty, stride, lift)`, gives every foot: in swing it lifts on a
smooth arc and is carried forward over the stance length; in stance it is planted and moves back in the body frame
at exactly body speed (stance length = stride x duty, so foot speed = stride per cycle). `_foot12` applies it to
each leg's rest point; the knee is solved by `_ik` with the model's own thigh and shin lengths, so bones never
stretch. `_body12` derives the body from the same legs: it sinks as each landing foot takes the weight and rises in
mid-stance, rolls away from a lifted leg toward the side carrying it, dips the nose on a fore-foot plant and lifts it
on a hind-foot plant. Carried guns lag the body's pitch (`_lag12`: the gun keeps the angle the body had 0.08 cycle
earlier). `motion12.gait` is written by `RV.gait12_data` from the same `_foot12` calls at the same cycle times as
the drawn frames ((i + 0.5) / n), and `move12_tile = 4 / stride`. Step-turn (`turnstep12_l` / `_r`, 4 frames): the
same timing, but planted feet turn back about the body centre while the body turns and the lifted foot swings round
ahead (sweep `turn` rad per cycle).

**Wheels.** Every wheel carries two opposite bead-lock bolts (new), four hub studs and eight tread blocks, so it
looks the same every half turn (`sym` 2). One move cycle = half a turn = pi x r metres, so the wheel turns by
distance / radius exactly (rolling without slip): `deg_per_frame` = 180 / frames. The hull rides its suspension:
bounce twice a cycle, pitch and a small roll once a cycle; each wheel has its own suspension travel; aerials whip
back.

**Tracks.** Link pitch 0.16 m (APC) / 0.15 m (seismic crawler); a move cycle is 0.64 / 0.60 m = 4 links exactly.
Grousers on the top run go forward and link joints on the ground run go back (the track is laid still on the
ground); road-wheel hubs (new) turn a quarter turn per cycle, radius D / (pi / 2) (0.41 m on the APC: Namer road
wheels are about that size). Not done: the upper run does not sag or ripple (L.track draws it flat and is shared).

**Spinning parts.** `units/<id>_spin.png` and `_spin@2x.png`, 8 phases, same cell, pivot and 8 facing rows. Each
phase is the model drawn with the part at that phase (`spin`) against the model drawn without it (`spin_off`);
only the pixels the part changes are kept, so the parts the body hides stay hidden. The part is drawn by `_spin12`:
a faint disc with each blade as a dark streak and a fading blur fan behind it. The loop turns one blade spacing
(360 / blades). Tail rotors turn 3 blade spacings per loop (3 x the main rotor's rate). Known limit: the approved
body picture keeps its still blades; over empty sky they show faintly through the layer.

**Recoil.** `fire12` per weapon class (`FIRE12`): gun / mortar / flechette (4 frames): shot at full recoil travel
with flash, mount at its furthest (hull rocked back / body squatting on the legs), return with a small overshoot,
settled. Autocannon and machine guns (5 frames): shot, mount back, a second round (the shudder of a burst),
overshoot, settled. Bore travel: heavy mech cannon 0.31 m (M256 120 mm: 304.8 mm), 30 mm and MGs enlarged to
0.1-0.22 m so they read at 10 px/m (unchanged from ANIM12). `kick12` is the runtime knock-back of the whole unit.

## Per unit

| Unit | kinds | move12 | gait / roll / track numbers | fire12 / kick12 | spin layer |
|---|---|---|---|---|---|
| a_g71_heavy_mech | walker | 12 | lateral sequence LH 0, LF 0.25, RH 0.5, RF 0.75; duty 0.75 (static crawl, 3 feet always down); stride 2.4 m (tile 1.67); lift 0.6 m; body sink 0.07 m, roll 0.022, pitch 0.012 rad; turret gun lags | cannon 4: barrel 0.31 m back, hull pitches back, squats; 0.15 m | - |
| a_g71_light_mech | walker | 8 | biped L 0, R 0.5, duty 0.6 (double support); stride 1.6 m; lift 0.32; sink 0.07, roll 0.045; arms swing against legs, guns lag | rotary gun 5 (burst); 0.06 m | - |
| a_cg_exo_mule | walker | 8 | lateral sequence, duty 0.75; stride 1.2 m; lift 0.22; sink 0.035, roll 0.03 (was a trot: a trot never has three feet down) | unarmed | - |
| a_cg_tracker | walker | 8 | lateral sequence, duty 0.7 (dog walk); stride 0.45 m (sized to the model's 0.44 m legs); lift 0.1 | bite 4: lunge, jaws, recover, settle; 0.03 m | - |
| a_cg_spider_killer | walker | 8 | alternating tripod (left rear + left front + right mid, then the others), duty 0.55; stride 0.8 m; lift 0.16 | flechette 4; 0.04 m | - |
| a_cg_apc | tracked | 6 | pitch 0.16 m, 4 links / cycle (0.64 m), road-wheel hubs r 0.41 m | 30 mm RWS 5 (burst), hull rocks; 0.05 m | - |
| a_cg_seismic_crawler | tracked | 6 | pitch 0.15 m, 4 links / cycle (0.60 m), hubs r 0.38 m | unarmed | - |
| a_cg_ghost_runner | wheeled | 6 | r 0.48 m, 30 deg / frame, half turn per 1.51 m | MG 5; 0.03 m | - |
| a_cg_net_ugv | wheeled | 8 | r 0.36 m, 22.5 deg / frame, half turn per 1.13 m | net mortar 4 (tube pack kicks back along its axis); 0.06 m | - |
| a_cg_suit_cage_truck | wheeled | 6 | r 0.5 m, 30 deg / frame | unarmed | - |
| a_cg_ward_coach | wheeled | 6 | r 0.66 m, 30 deg / frame | RWS MG 5; 0.03 m | - |
| a_cg_medevac_hook | spin | (air) | - | unarmed | rotor, 4 blades (90 deg / loop), tail rotor 3 x; hz 24 / 28 / 28, ramp 3 s, skip parked |
| a_cg_watch_rotor | spin | (air) | - | 30 mm chin gun 5; 0.04 m | rotor, 4 blades + tail; hz 24 / 28 / 28, ramp 3 s, skip parked |
| a_cg_qrf_vtol | spin | (air) | - | door MG 5; 0.02 m | two 3-blade proprotors counter-rotating (120 deg / loop); hz 24 / 28 / 28, ramp 3 s, skip parked |
| a_cg_decoy_flare | spin, hover | (air) | - | unarmed | 4 two-blade props, pairs counter-rotating (180 deg / loop); hz 32, ramp 0.4 s |
| a_cg_sensor_drone | spin | (air) | - | unarmed | pusher fan at the duct exit, 3 blades; hz 20 / 24 / 24, ramp 0.8 s |
| a_cg_shade_dart | jet, hover, spin | (air) | - | unarmed | 4 lift fans, 3 blades; hz 20 hover; skipped on every move frame (in cruise the louvres are shut and it flies on its jet) |
| a_cg_cap_knife | jet | (air) | - | wing-root cannon 5; 0.02 m | - (turbojets: no visible spinning part) |

`hz` are display phase rates, not true rotor speeds: a real main rotor turns about 4-5 times a second (blade pass
around 17 Hz for four blades), far above what a sprite loop can show without strobing; 24-32 phases a second on an
8-phase loop reads as a fast blur. Rotor rpm was not confirmed by the search (see sources).

## Sources (web searches, 2026-12-03)

- Gait: duty factor 0.75 or more keeps three feet down in a lateral-sequence crawl; mammal walk order LH, LF, RH, RF:
  https://Www.wikipedia.org/wiki/Gait , https://pmc.ncbi.nlm.nih.gov/articles/PMC7805771 ,
  https://elib.dlr.de/211636/1/Master_Thesis_Gaisser.pdf (quasi-static crawling quadruped), and the second-wave
  sources in `roster.md` (RVC dog gait, alternating tripod in insects).
- Tank gun recoil: M256 120 mm recoil stroke 304.8 mm: https://en.wikipedia.org/wiki/M256_(tank_gun) .
- Rotors: four-blade main and tail rotors on the UH-60: https://www.wikipedia.com/wiki/UH-60 . RPM figures were not
  found in the search; the speeds above are from general knowledge and are display rates.
- Wheels and tracks: rolling without slip and the track laid still on the ground are kinematics, not a search.
