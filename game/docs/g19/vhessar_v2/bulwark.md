# Bulwark (Vhessar v2, Ritual soldier caste, heavy shield soldier)

The bulkiest caste soldier: 3.00 m to the hood crown (shot list size_m 3.0), bulk 1.35, apex-predator body with a wide
war-hood and the cobra eye-mark (no horns), heavy serpent-forged power armour, a hood-shaped tower shield of overlapping
scale plates on the left arm (bronze rim, team-enamel field, the hood's false eyes facing the enemy, bronze boss, ground
spike) and a short heavy fang-blade. Traces to the owner answers: Q1 A apex predator, Q2 A 3.0 m, Q4 heavy power armour,
Q8 A hood flares before strikes, Q10 A Ritual-soldier war-hood, NO horns, Q11 A + C bite + fang-blade. Wall plant
(SPEC_v2 row, shot list brief): slams the shield into the ground, it unfolds wider and a venom-light barrier rises from its
edge. The v2 concept replaced the v1 ziggurat shield with the cobra-hood tower shield; the sprites follow the
owner-approved concept sheet `bulwark_v2_concept.png`.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | crouched behind the shield, blade low, breathing bob, the hood breathes (flare 0.34..0.46), tongue tasting, head scans, tail sway |
| walk | move | 8 | 9 | yes | heavy digitigrade gait loop (ph = j/8, stride 0.8), shield carried forward with a slight bob, blade arm swinging low |
| shield_bash | attack | 6 | 10 | no | hood flares, steps back with the shield drawn in (wind-up), lunges shield-first, the boss hits (burst + speed streaks), drives through, recovers |
| wall_plant | signature | 6 | 8 | no | raises the shield high (wind-up), slams it into the ground (burst), the plates fan 35 % wider while the barrier of bars and scan lines rises to 3.4 m wide and 2.7 m high, holds behind it with tongue out |
| block | defense | 4 | 8 | no (holds last) | crouches behind the raised shield with the head tucked, a blow sparks off the rim, holds the block |
| death | death | 6 | 8 | no | staggers and topples backward, the shield falls away and lies face-up beside the body, the blade drops; the hood folds, eye, conduit, blade-channel and shield-eye glow fade to dead alloy; armour stays on; ends lying still |

Parts: K.predator (h 3.54, bulk 1.35, hood 1.5 x 0.8, tail 1.05, hunch 0.15, head 1.25, 6 bands); g18_vh2_armour_lib
armour (wt 1.3: six-row scute breastplate on a bronze keel, gorget, three-lame pauldrons with enamelled team caps and
outward spurs, vambraces and greaves with blade spurs and knee spikes, faulds and long tassets with enamelled front and
back tassets, enamelled back plate, venom conduits); cobra-hood tower shield (1.9 x 1.15 m, flares 35 %); fang-blade.
FX (FX pass only): bash burst + speed streaks, wall barrier + slam burst, block sparks.

Team colour: shield field, enamelled pauldron caps, front and back tassets, back plate (team mask). Measured at 1x: at
least 47 team px per facing in idle and at least 40 in every walk frame and facing; no 1x widening was needed.

ORCH defaults (builder): wind-ups (bash step-back, wall shield raise) at full hood flare; the barrier grows with `wall`
0..1 (width 45 % -> 100 %, height 0 -> 2.7 m) and the slam burst shows only while it rises; block plays once and holds;
death falls backward and the shield is dropped face-up beside the body from frame 3; glow dimmed via the armour_lib glow
option; fps values. Concept pose 4 "fang stab" is not in the frozen shot list and is not shipped as a set.

Cell 92 x 84 px at 1x (10 px/m), pivot (45, 58).

Files: `tools/art/g18_vh2_bulwark.gd` (sets, build, poses), `tools/art/g18_vh2_armour_lib.gd`;
`docs/g19/vhessar_v2/bulwark/` (sheets 1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).
