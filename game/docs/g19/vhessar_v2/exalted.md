# Exalted (Vhessar v2, Hierarch caste, duel champion)

Elite bodyguard of the Hierarch and its stand-in for the Duel ritual: 3.29 m to the hood crown in the ready crouch
(shot list size_m 3.29), the most muscular caste (bulk 1.25), apex-predator body with a huge war-marked hood (no rim, no
horns), serpent-forged armour lighter than the Hierarch's, a long two-handed sickle fang-glaive (khopesh crescent, venom
channel, bronze hood-collar, back spike). Traces to the owner answers: Q1 A apex predator, Q2 A 3.3 m, Q4 power armour
(lighter), Q8 A hood flares before strikes, Q10 A huge hood with the war eye-mark, NO horns, Q11 A + C bite + glaive.
Duel challenge (shot list brief and SPEC_v2 row): plants the glaive, raises a fist, flares, tongue out, a ring of seed /
venom light marks the duel circle. Sprites follow the owner-approved concept sheet `exalted_v2_concept.png`.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | ready crouch, glaive slanted one-handed, breathing bob, the hood breathes (flare 0.36..0.48), tongue tasting, head scans, tail sway |
| walk | move | 8 | 10 | yes | digitigrade gait loop (ph = j/8), glaive at the ready, free arm swings, tail counter-sways |
| glaive_strike | attack | 6 | 10 | no | hood flares, body coils right with the glaive cocked back high (wind-up), full sweep with the crescent venom trail and a burst at the blade (impact), follow-through across the body with the trail shortening, recover, ready |
| duel_challenge | signature | 8 | 8 | no | lifts the glaive, slams the butt into the ground (sparks, the ring starts), raises the left fist, hood at full flare and tongue out while the 2.7 m duel ring (ticks + an outer broken ring at 3.05 m) spreads, roars, holds the challenge |
| parry | defense | 4 | 8 | no (holds last) | drops into the crouch, glaive braced two-handed across the body, a blow glances off in sparks, holds the guard |
| death | death | 6 | 8 | no | rocks back and topples backward, the glaive falls aside; the hood folds, eye, conduit and venom-channel glow fade to dead alloy; armour stays on; ends lying still |

Parts: K.predator (h 3.79, bulk 1.25, hood 1.6 x 0.95, no rim, tail 1.05, hunch 0.1, head 1.3, 7 bands);
g18_vh2_armour_lib armour (wt 0.8: five-row scute breastplate on a bronze keel, gorget, two-lame pauldrons with enamelled
team caps and no spikes, vambraces and greaves with blade spurs, faulds and tassets with enamelled front and back
tassets, enamelled back plate, venom conduits); sickle fang-glaive. FX (FX pass only): slash trail + burst, duel rings +
plant burst, parry sparks.

Team colour: enamelled pauldron caps, front and back tassets, back plate (team mask). Measured at 1x: at least 10 team
px per facing in idle and at least 8 in every walk frame and facing; no 1x widening was needed.

ORCH defaults (builder): wind-up coils the body (twist +0.4) with the glaive cocked back; the slash trail shortens on the
follow-through; the plant burst shows only while the ring is spreading; duel ring radius 2.7 m (concept); parry plays once
and holds; death falls backward (the Hierarch falls forward) with the glow dimmed (armour_lib glow option); fps values.
Concept pose 2 "venom spit" is not in the frozen shot list and is not shipped as a set (build() still supports `spit`).

Cell 104 x 100 px at 1x (10 px/m), pivot (52, 72).

Files: `tools/art/g18_vh2_exalted.gd` (sets, build, poses), `tools/art/g18_vh2_armour_lib.gd`;
`docs/g19/vhessar_v2/exalted/` (sheets 1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).
