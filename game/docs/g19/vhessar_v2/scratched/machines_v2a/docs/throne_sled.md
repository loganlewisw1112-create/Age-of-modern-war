# Throne Sled (Vhessar v2, serpent-forged command dais)

Command dais, 7.1 m (shot list `size_m`; about 6.9 m across the coil, 6.5 m to the canopy top, 20 m of hull). Sprites are built from the approved
model in `sheets/throne_sled_v2_concept.png` (owner approved 2026-12-10 15:59). The look is unchanged.

Traces to:
- SPEC_v2 section 2: a serpent-forged dais that slithers on a coiled hull, carrying a seated Hierarch under a hood-canopy. Aura; ritual stage.
- Q3 A / Q13 A: serpent-forged hull, slithers, coils; no legs, no boxes, no single eye.
- The Lancer vocabulary from the 12:52 redesign (Q7 to Q11).
- The Hierarch:
  - Q2: 3.3 m.
  - Q4: power armour under a torn dark mantle.
  - Q10: huge hood with a bronze circlet.
  - Built with `K.predator`, crouched onto a blade throne.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | Canopy-hood breathing, the serpent head scans over the throne, the Hierarch's hood breathes and his head turns, the venom light pulses |
| move | move | 8 | 10 | yes | The coil loosens and the tail sidewinds: the wave travels one full period toward the tail over 8 frames. The dais rides on top with a slight bob |
| sun_disc | attack | 6 | 10 | no | The venom-light beam; the set id is kept. Wind-up: the canopy-hood rears and flares as the Hierarch raises his arm to point. Then the jaws drop and the beam with shock rings fires over his head, peaks, thins, and everything recovers |
| ritual_stage | signature | 8 | 8 | no | The coil braces (squeezes in, the deck dips, the Hierarch grips). Then it unrolls into a wide ring as a venom-light arena ring spreads round the dais and the dorsal fins rise. It holds, and the Hierarch raises both arms |
| aura_ward | defense | 4 | 6 | no, holds | The canopy closes down over the throne and a cage of venom-light meridians grows up from the deck; plays once and holds |
| disrupted | disrupted | 6 | 8 | no, holds | EMP: the coil sags, the deck drops, the neck and canopy droop over the throne. Conduits and slits flicker dark (glow 0.05 / 0.4 / 0.05 / 0.22 / 0 / 0) and sparks jump off the plates. The Hierarch braces; it holds dark |
| death | death | 6 | 8 | no | The neck twists away and crashes down behind the dais, the canopy folds, the coil settles and the glow fades. The Hierarch slumps in the throne. Ends still |

Cell 164 x 142 px at 1x, pivot (82, 87) at the dais centre. Measured with `scratch/s1_bbox.gd` over every frame and facing (beam, arena and cage included) plus a 4 px margin.

Parts: shared machines lib with these calls:
- hull (46 plate rings, team plate every 5th ring)
- core hump on the front coil
- jaw-gun head (hk 0.8, fang cannons, brow slits)
- 2-layer canopy hood (outer bottom blade = team)

Unit parts:
- the dais: a pedestal drum of upright blades, plus a star deck of radial plates (4 team plates) with bronze crown teeth and glowing seams
- the blade throne
- the seated Hierarch (`K.predator` with breastplate, pauldrons and vambraces, plus a torn mantle with team strips)

Effects (skipped on the body pass, `K.FX`): beam, arena ring, ward cage, EMP sparks.

Pose keys added for M4: `bl` (beam length); `arena` and `ward` now scale the ring radius and the cage height (1.0 gives the
approved look); `hier` arm and head poses blend between keys (`_hmix`). From the lib: `sag`, `spark` / `sseed`, and a dark glow level.

ORCH defaults (builder):
- The sprite beam is 6 m long, not the 9 m of the concept sheet.
- The ritual-stage brace is the coil squeezing in before it unrolls, per the rule that the coil braces for the ritual stage.
- The death throws the neck behind the dais so it never crashes onto the Hierarch.
- The Hierarch survives the EMP (he braces); he slumps at death.
- No root motion.
- fps values as in the table.

Files:
- `tools/art/g18_vh2_throne_sled.gd` and `tools/art/g18_vh2_machines_lib.gd`
- `docs/g19/vhessar_v2/throne_sled/`: sheets 1x/@2x + masks, icon, manifest, contact sheet, `preview/*.gif`
- Evidence: `/home/claude/vh18/v2/evidence/throne_sled/`
