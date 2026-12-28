# Planter (Vhessar v2, Planter caste, beachhead priest)

Planter-caste priest of the seed: 2.85 m to the hood crown standing (shot list size_m 2.85), apex-predator body (cobra
hood, forked tongue, slit acid pupils, long fangs, long hooked claws). Dark green-black robe in two layers of torn
panels with slits at the knees and the tail, a torn mantle over the shoulders, a cloth cowl over the skull with the acid
eyes burning from its shadow, and the narrow tall priest hood behind it. It carries the Mesopotamian bucket and cone,
rebuilt as serpent-forged bronze: the seed vessel (coiled-serpent ridges, fang feet, seed-light heaped in it) hangs
from the left hand, the cone of fang-scales with its seed-lit tip is raised in the right. Traces to the owner answers:
Q1 A apex predator, Q2 A size, Q4 dark robe + torn mantle (Planters), Q7 A palette, Q10 A narrow tall priest hood and NO
horns, Q11 A bites when cornered (shown on the concept sheet; not a sprite set, see below). Sprites follow the
owner-approved concept sheet `planter_v2_concept.png` (approved 2026-12-10 15:59).

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing bob, the hood breathes (flare 0.23..0.37), tongue flick, head scans, seed-light in the vessel and cone tip pulses, tail sway |
| walk | move | 8 | 10 | yes | digitigrade gait loop (ph = j/8, stride 0.9); the robe panels swing with the leg on their side; the vessel swings on its arm, the cone is carried high, tail counter-sways |
| cone_strike | attack | 6 | 10 | no | ready; wind-up: hood flares full, jaw parts, the cone is hauled up and back overhead; the cone comes down with the seed-light arc starting; impact (arc, burst at the tip, dust ring); follow-through with the burst fading and the ring spreading; recover |
| plant_seed | signature | 8 | 8 | no | the cone is raised, dipped, the priest kneels and presses the tip to the ground; the seed sprouts and grows (0.1..1.0), the emerald seed-ground ring spreads (rings 0..2.1 m plus tick marks, young blades inside); holds the press while the ring settles |
| shroud | defense | 4 | 8 | no (holds last) | hunkers under the mantle, arms crossed over the head, the seed-light cocoon of arcs and leaf shards closes round it and a ground ring rises; holds |
| death | death | 6 | 8 | no | knees buckle, sags onto its knees and slumps forward into a heap under the robe, head down on the ground; cone drops, hood folds, eyes and seed-light fade out; ends still |

Parts: K.predator (h 3.2, bulk 1.0, hood 0.78 x 1.3 narrow tall, tail 1.15, hunch 0.35, head 1.3, 6 bands);
g18_vh2_robes_lib robe body (V-neck), two-layer torn skirt (team hem band), torn mantle, team stole (front + spine),
cord belt, long claws, armlets, acid eyes, cowl; unit file: seed vessel, cone, sprout + seed-ground ring, strike arc,
shroud cocoon. FX (FX pass only, no outline): strike arcs + burst + dust ring, seed-ground rings and blades, shroud
cocoon arcs, leaf shards and ring, venom spray.

1x readability: bone-bead strings, cord plaques, the vessel's bone-tooth rim and plaques and the armlet bead bands are
drawn at @2x only (sub-pixel speckle at 1x); the belt keeps one bronze ring per string at 1x. Nothing else changed at 1x.

Team colour: the stole down the chest and the spine, the hem band round the outer robe (team mask). Measured at 1x:
at least 13 team px per cell in idle, 10 through every walk frame / facing, 4 at the low point (plant_seed press seen
from behind). No 1x widening was needed.

ORCH defaults (builder):
- The seed-ground ring is 2.1 m in radius, plus tick marks at 2.2..2.7 m. The cell is sized for it.
- In the cone strike, the wind-up raises the cone overhead and behind. The strike arc grows from the top during the down-stroke.
- Robe walk swing: each skirt panel's hem moves with the gait position of the leg on its side (front panels 0.85,
  back panels 0.45 weight). The cloth rides on the striding thigh and does not show the leg cutting through it.
- Shroud plays once and holds.
- Death ends in a slumped kneeling heap, not a full topple. A full forward fall on this rig stands the tail straight up.
- The concept's "venom bite" pose is not in the frozen shot list, so it is not shipped as a set. The bite stays in the model (pose key `bite`).
- fps values.

Cell 118 x 78 px at 1x (10 px/m), pivot (59, 47): the width is for the seed-ground ring in plant_seed.

Files: `tools/art/g18_vh2_planter.gd` (sets, build, poses, vessel, cone), `tools/art/g18_vh2_robes_lib.gd`;
`docs/g19/vhessar_v2/planter/` (sheets 1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).
