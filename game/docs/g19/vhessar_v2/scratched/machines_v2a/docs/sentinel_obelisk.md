# Sentinel Obelisk (Vhessar v2, anti-air tower-serpent)

Anti-air serpent-machine. 15 m along the body; it stands about 7.5 m to the crown when coiled upright, per the approved model.
The shot list gives `size_m` 5.6, which goes into the manifest; the model is not rescaled. Sprites are built from the approved model in
`sheets/sentinel_obelisk_v2_concept.png` (owner approved 2026-12-10 15:59). The look is unchanged. Traces to:
- SPEC_v2 section 2: an anti-air serpent that slithers, then coils upright into a tower and fans its hood-prow skyward to fire. It uproots by uncoiling.
- Q3 A / Q13 A: serpent-forged hull, no legs, no boxes, no single eye.
- The Lancer vocabulary from the 12:52 redesign (Q7 to Q11), with a full ring of jagged blades as the "hood crown", and fang cannons firing flak bolts.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | Planted tower: crown breathing, slow sway of the reared neck, head scan, the venom light pulses |
| move | move | 8 | 10 | yes | Sidewinder loop low on the ground (approved SLITHER pose): the wave travels one full period toward the tail over 8 frames, crown folded, head up |
| plant | signature | 8 | 8 | no | Coil-up: it stops, draws back, and the tail winds into a braced coil base (the approved mid COIL-UP pose). Then the front 5.6 m rears into the swaying tower and the crown lifts; the venom light swells and settles |
| aa_fire | attack | 6 | 10 | no | Wind-up: head and crown turn skyward and the crown flares to full, jaws open. Then the fang cannons and throat fire 3 flak bolts upward with a muzzle flash. The bolts climb and burst into stars of venom shards, and the head comes down as the bursts fade |
| uproot | move | 6 | 8 | no | Uncoil: the coil-up played back, ending in the travel pose |
| bulwark_field | defense | 4 | 6 | no, holds | The crown spreads as a canopy and jagged venom-light rings rise round the tower; plays once and holds |
| disrupted | disrupted | 6 | 8 | no, holds | EMP: the tower sags and leans, the head and crown droop. Conduits, core and brow slits flicker dark (glow 0.05 / 0.4 / 0.05 / 0.22 / 0 / 0). Sparks jump off the plates; it holds dark |
| death | death | 6 | 8 | no | The tower slumps down into its own coils (the reared part shortens from 5.6 m to 2.2 m), the head and crown fall forward, the glow fades. Ends lying still |

Cell 228 x 200 px at 1x, pivot (114, 139). Measured with `scratch/s1_bbox.gd` over every frame and facing (flak and rings included) plus a 4 px margin.

The pivot is the centre of the coil when planted. In the travel pose the body is shifted 4 m forward (`off`), so the pivot sits about a third of the way down the 15 m body instead of at the neck. Plant and uproot blend that shift: the serpent draws back over its coil as it rears.

Parts: shared machines lib with these calls:
- hull (37 plate rings, team plate every 4th ring)
- core hump (k 0.75) on the coil
- jaw-gun head (hk 0.72, fang cannons, brow slits)
- 2-layer crown of 7 + 6 blades per side (outer bottom blade = team)

Effects (skipped on the body pass, `K.FX`): flak bolts, bursts, muzzle flash, bulwark rings, EMP sparks.

Pose keys added for M4:
- `fk`: volley flight phase.
- `fr`: volley range scale in the cell.
- `bk`: burst size.
- From the lib: `sag`, `spark` / `sseed`, and a dark glow level below 0.12.

ORCH defaults (builder):
- The flak volley is drawn at 0.42 of the concept range so the bursts stay inside the cell. They burst about 3 m above the crown, not 5 to 7 m. The game's projectiles carry the real range.
- Travel-pose shift of 4 m.
- The death is a slump into its own coils, not a topple: a 15 m topple would double the cell.
- No root motion.
- fps values as in the table.

Files:
- `tools/art/g18_vh2_sentinel_obelisk.gd` and `tools/art/g18_vh2_machines_lib.gd`
- `docs/g19/vhessar_v2/sentinel_obelisk/`: sheets 1x/@2x + masks, icon, manifest, contact sheet, `preview/*.gif`
- Evidence: `/home/claude/vh18/v2/evidence/sentinel_obelisk/`
