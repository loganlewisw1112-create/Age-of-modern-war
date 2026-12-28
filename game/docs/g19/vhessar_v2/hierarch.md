# Hierarch (Vhessar v2, Hierarch caste, hero-commander)

Hero-commander in serpent-forged power armour under a torn dark mantle: 3.30 m to the hood crown standing (shot list
size_m 3.3), apex-predator body (cobra hood, forked tongue, slit acid pupils, long fangs). Beam glaive with a paired fang
head, venom channel and emitter crystal. Traces to the owner answers: Q1 A apex predator, Q2 A 3.3 m, Q4 power armour +
mantle, Q8 A hood flares before strikes, Q10 A huge hood with a bronze circlet on its rim and NO horns, Q11 A + C bite +
beam weapon. Its hood-flare aura buffs nearby Vhessar (SPEC_v2 row). Same character as the seated Hierarch on the Throne
Sled. Sprites follow the owner-approved concept sheet `hierarch_v2_concept.png` (approved 2026-12-10 15:59).

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | glaive upright at its side, breathing bob, the hood breathes (flare 0.36..0.48), tongue flick, head scans, tail sway |
| walk | move | 8 | 10 | yes | digitigrade gait loop (ph = j/8), glaive carried upright, free arm swings, tail counter-sways, mantle and tassets follow |
| lance_beam | attack | 6 | 10 | no | hood flares, wind-up with the glaive drawn back and jaw parting, glaive levels, fang head fires the venom-light beam (4.9 m drawn, pulse rings, burst), recoil with the beam fading, recover |
| melammu_aura | signature | 8 | 8 | no | rears up, hood spreads to full flare, glaive raised high, acid-glass arcs fan out behind the hood and ground rings swell to 3.4 m and pulse, tongue flicks, then settles |
| guard | defense | 4 | 8 | no (holds last) | crouches, plants the glaive butt, ward arc of venom light and a ground ring rise in front; holds the guard |
| death | death | 6 | 8 | no | knees buckle, topples forward, the glaive falls flat; the hood folds, eye, conduit and crystal glow fade to dead alloy; armour stays on; ends lying still |

Parts: K.predator (h 3.65, bulk 1.15, hood 1.55 x 0.95 with BRONZE_L circlet rim, tail 0.9, head 1.25, 6 bands);
g18_vh2_armour_lib armour (scute breastplate on a bronze keel, segmented gorget, layered pauldrons with enamelled team
caps and spikes, vambraces and greaves with blade spurs, faulds and tassets with enamelled front and back tassets,
enamelled back plate, venom conduits) and torn mantle (every third strip team-dyed); beam glaive (haft, cobra-hood collar,
emitter crystal, paired fang blades). FX (FX pass only): beam + pulse rings + burst, aura arcs + ground rings, ward arc + ring.

Team colour: enamelled pauldron caps, front and back tassets, back plate, mantle strips (team mask). Measured at 1x: at
least 22 team px per cell in every set, 31 through the walk cycle; no 1x widening was needed.

ORCH defaults (builder): the beam is drawn 4.9 m and flies level (range is set in game); the aura arcs are fanned into
three planes (+-0.55 rad) so they read as a dome from the side facings; idle/walk hood flare kept at ~0.42 so the full
flare (1.0) of every wind-up reads at 1x; guard plays once and holds; death falls forward with the glaive flat and the
glow dimmed to dead alloy (armour_lib glow option); fps values. Concept pose 4 "fang cleave" is not in the frozen shot
list and is not shipped as a set.

Cell 240 x 132 px at 1x (10 px/m), pivot (120, 88): the beam needs the width in the screen-horizontal facings 1 / 5.

Files: `tools/art/g18_vh2_hierarch.gd` (sets, build, poses), `tools/art/g18_vh2_armour_lib.gd`;
`docs/g19/vhessar_v2/hierarch/` (sheets 1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).
