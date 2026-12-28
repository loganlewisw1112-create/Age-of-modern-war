# Thorn-warden (Vhessar v2, Planter caste, beachhead guard)

The Thorn-warden is the Planter-caste guard of the beachheads. It stands 2.91 m to the hood crown and 3.30 m reared in the thorn-wall stamp (shot list size_m 2.91).

- **Body:** the apex-predator body: cobra hood, forked tongue, slit acid pupils, long fangs, long hooked claws.
- **Robe and hood:** a dark robe in two layers of torn panels, slit for the legs and the tail, over faceted bone plate. A torn mantle and a cowl over the narrow tall priest hood; the acid eyes glow from the cowl's shadow.
- **Bone plate:** a bone breastplate in a wide V, bone pauldrons with spurs pointing out and back (never up), vambraces, and greaves with knee spurs.
- **Flail:** a thorned flail with a root-wood haft, bronze bands, a team rag, a bronze chain and a thorned bone head with acid tips.

It traces to these owner answers:
- Q1 A: apex predator.
- Q2 A: size.
- Q4 and the SPEC row: robe over bone plate.
- Q7 A: palette.
- Q10 A: narrow tall priest hood, NO horns.
- Q11 A: every unit bites. The bite is on the concept sheet but is not a sprite set (see ORCH defaults).

The sprites follow the owner-approved concept sheet `thorn_warden_v2_concept.png` (approved 2026-12-10 15:59).

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | Breathing bob, the hood breathes (flare 0.23 to 0.37), tongue flick, head scans, the flail head sways on its chain, tail sway |
| walk | move | 8 | 10 | yes | Digitigrade gait loop (ph = j/8, stride 0.9); the robe panels swing with the leg on their side; the flail head swings like a pendulum against the stride; the free arm swings, the tail counter-sways |
| thorn_lash | attack | 6 | 10 | no | Ready. Wind-up: the hood flares full and the flail is raised overhead, its head swinging behind. The flail comes over the head with the three-line trail. Impact: the head bursts on the ground with a dust ring. Follow-through as the burst fades, then recover. |
| thorn_wall | signature | 8 | 8 | no | Rears with the hood full and a foot raised. Stamps; rings, dust and cracks run out. The row of bone thorns bursts from the ground about 2 m ahead, centre first, and spreads to all 7 (with smaller thorns crowding each). Holds, then settles with the wall standing. |
| root_guard | defense | 4 | 8 | no (holds last) | Hunkers behind the flail held across as a bar; thorned roots spiral up both legs from the ground; a ground ring. Holds. |
| death | death | 6 | 8 | no | The knees buckle; it sags onto its knees and slumps forward into a heap under the robe, head down. The flail drops to the ground and the eyes fade out. Ends still. |

## Parts

- **K.predator:** h 3.3, bulk 1.12, hood 0.8 x 1.2 (narrow tall), tail 1.2, hunch 0.25, head 1.25, 6 bands.
- **`g18_vh2_robes_lib`:** robe body (wide V), two-layer torn skirt (team hem band), torn mantle, team stole (front and spine), cord belt, long claws, acid eyes, cowl, bone thorns.
- **Unit file:** bone plate, pauldrons, thorned flail, roots, cracks, dust, lash trail.
- **FX (FX pass only, no outline):** lash trail arcs, burst, ground rings, dust, glowing cracks, venom spray.
- **Body pass (so they keep their outline):** the thorn spikes of the wall and the roots of the root guard. They are physical growth.

## 1x readability

At 1x these are drawn only at @2x, because they become sub-pixel speckle:
- bone-bead strings and cord plaques
- the haft thorns of the flail

The belt keeps one bronze ring per string at 1x.

## Team colour

Team colour is on the stole down the chest and the spine, the hem band round the outer robe, and the flail rag (team mask). Measured at 1x:
- idle: at least 20 team px per cell
- walk: 13 through every frame and facing
- low point: 7 (root guard hunkered, seen from behind)

No 1x widening was needed.

## ORCH defaults (builder)

- **Thorn wall:** the thorns grow centre first (growth = clamp(1.5 wall - 0.5 |u|)).
- **Wall ground ring:** the concept's 2.2 m ring round the wall is drawn at 1.0 to 1.6 m in the sprites. The full ring would double the cell for a faint FX line. The thorn row itself is unchanged: 7 thorns, about 2 m ahead, ±1.9 m wide.
- **Stamp effects:** rings, dust and cracks start only when the foot comes down.
- **Root guard:** plays once and holds.
- **Death:** it ends in a slumped kneeling heap, not a full topple. A full forward fall on this rig stands the tail straight up.
- **Venom bite:** the concept's "venom bite" pose is not in the frozen shot list, so it is not shipped as a set. The model keeps the pose key `bite`.
- **fps values.**

## Cell

108 x 84 px at 1x (10 px/m), pivot (54, 58). The top margin is for the lash trail over the head.

## Files

- `tools/art/g18_vh2_thorn_warden.gd` (sets, build, poses, flail, plate)
- `tools/art/g18_vh2_robes_lib.gd`
- `docs/g19/vhessar_v2/thorn_warden/` (sheets 1x/@2x and masks, icon, manifest, contact sheet, preview/*.gif)
