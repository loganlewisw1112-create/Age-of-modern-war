# Mender (Vhessar v2, Planter caste, healer priest)

Planter-caste healer priest: 2.84 m to the hood crown standing, 3.39 m to the seed pod (shot list size_m 2.84).
Apex-predator body: cobra hood, forked tongue, slit acid pupils, long fangs, long hooked claws. It wears the dark robe
in two layers of torn panels with slits at the knees and tail, a torn mantle, a cowl with the acid eyes burning in its
shadow, and the narrow tall priest hood. Gear: seed-pod gourds and bone-bead cords on the belt, bronze and bone
armlets. It carries the living staff: twisted root-wood with an acid sap vein, thorns, bone bindings, a bronze serpent
coil, and a glass seed pod in a cradle of bone petals.

Traces to the owner answers:
- Q1 A: apex predator.
- Q2 A: size.
- Q4: dark robe and torn mantle (Planter caste).
- Q7 A: palette.
- Q10 A: narrow tall priest hood, NO horns.
- Q11 A: every unit bites. The bite is on the concept sheet but is not a sprite set (see below).

Sprites follow the owner-approved concept sheet `mender_v2_concept.png` (approved 2026-12-10 15:59).

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | Leans on the planted staff. Breathing bob, the hood breathes (flare 0.23 to 0.37), tongue flick, head scans, the pod pulses, tail sway. |
| walk | move | 8 | 10 | yes | Digitigrade gait loop (ph = j/8, stride 0.9). The robe panels swing with the leg on their side. The staff is carried and swings with the stride, the free arm swings, the tail counter-sways. |
| sap_lash | attack | 6 | 10 | no | 1. Ready. 2. Wind-up: hood flares to full, jaw parts, the staff swings back over the shoulder with the pod blazing. 3. The staff whips forward and the sap whip cracks out of the pod (0.45 length). 4. The whip reaches its full 3.2 m, curls to the ground and spatters with a burst. 5. Recoil (0.7). 6. Recover. |
| relink | signature | 8 | 8 | no | 1. Raises the staff. 2. Holds it high with the pod blazing. 3. Plants it. 4–5. The venom-light tether reaches out to the link marker (0.12, 0.5, then 1.0). 6. The glyph rings bind on the marker. 7–8. A pulse bead runs down the tether twice. Holds the link. |
| regrow | defense | 4 | 8 | no (holds last) | Kneels on the planted staff. Venom veins knit over the skin, the rings of knitting light rise one by one, motes, a ground ring. Holds. |
| death | death | 6 | 8 | no | Knees buckle. It sags onto its knees and slumps forward into a heap under the robe, head down. The staff falls flat, pod and eyes fade out. Ends still. |

## Parts

- K.predator: h 3.2, bulk 0.95, hood 0.72 x 1.25 (narrow tall), tail 1.2, hunch 0.3, head 1.3, 7 bands.
- `g18_vh2_robes_lib`: robe body, two-layer torn skirt with the team hem band, torn mantle, team stole (front and spine), cord belt, long claws, armlets, acid eyes, cowl, venom veins.
- Unit file: living staff, gourds, sap whip, relink tether and marker, regrow rings and motes.
- FX pass only (no outline): sap whip with barbs, burst and spatter; tether with pulse, rings, glyphs and ground rings; regrow arcs, motes and ring; pod flare burst; venom spray.

## 1x readability

These are drawn at @2x only, because at 1x they turn into sub-pixel speckle:
- bone-bead strings and cord plaques
- the staff's bone-bead bindings and thorns
- armlet bead bands

The belt keeps one bronze ring per string at 1x. The staff's silhouette, coil and pod stay at 1x.

## Team colour

The stole down the chest and the spine, and the hem band round the outer robe (team mask). Measured at 1x:
- idle: at least 13 team px per cell
- walk: at least 12 in every frame and facing
- low point: 6 (regrow kneeling, seen from behind)

No 1x widening was needed.

## ORCH defaults (builder)

- **Relink tether:** the concept draws it about 4.6 m off-panel. In the sprites it ends on an in-cell link marker (glyph rings and a ground ring) about 2 m out, standing for the beast. In the game the real tether is drawn to the target. The concept pose in `poses()` is unchanged; `sets()` overrides `link`.
- **Sap whip:** 3.2 m long. At part length it reaches forward at pod height and does not hang to the ground.
- **Regrow:** plays once and holds.
- **Death:** ends in a slumped kneeling heap, not a full topple. A full forward fall on this rig stands the tail straight up.
- **Venom bite:** the concept's "venom bite" pose is not in the frozen shot list, so it does not ship as a set. The model keeps the `bite` pose key.
- **fps values:** chosen by the builder.

## Cell

174 x 100 px at 1x (10 px/m), pivot (87, 57). The width is needed for the 3.2 m sap whip in the screen-horizontal facings.

## Files

- `tools/art/g18_vh2_mender.gd` (sets, build, poses, staff, gourds)
- `tools/art/g18_vh2_robes_lib.gd`
- `docs/g19/vhessar_v2/mender/` (sheets 1x and @2x with masks, icon, manifest, contact sheet, `preview/*.gif`)
