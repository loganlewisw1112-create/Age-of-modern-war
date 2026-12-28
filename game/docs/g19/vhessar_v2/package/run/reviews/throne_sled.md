# M5 review: throne_sled (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/throne_sled_v2_concept.png`. Crops: `reviews/m5/throne_sled_comp_p0.png`, `_p1.png`, `throne_sled_zoom1x.png`. Verifier re-run: `reviews/m5/throne_sled-verify.log` = `VERIFY throne_sled PASS checks=179`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | coiled war-serpent round a blade pedestal, star deck, neck pillar with a blade-hood canopy over a seated Hierarch, venom-light beam, ring arena, venom cage | All present (p0 idle 4x). The back facings show the fanned canopy with acid vanes as on the BACK panel. ritual_stage unrolls the coil into a ring arena (p0/p1). aura_ward is a venom cage. |
| 2 | Scary | | The jagged canopy fan and blade deck break the outline in every facing. Dark alloy and bronze. Not a blob. |
| 3 | Size | 7.1 m | Idle 7.0-8.2 m wide, ~8.7 m screen height (incl. iso depth). Matches the sheet's 6.9 m coil and 6.5 m canopy. |
| 5 | Sensors/fangs @2x | | sun_disc facing 3 @2x: the canopy head's open jaw with bronze fangs reads; twin slits; no single eye. Seated Hierarch shows hood and tongue. |
| 6 | Wind-up | | sun_disc f0-f1 the canopy head rears and the jaw opens, f2-f3 beam with shock rings, f4-f5 recover. ritual_stage f0-f2 gathers, then the ring spreads. |
| 7 | Defense / disrupted / death | | aura_ward closes the cage and holds. disrupted: the canopy folds down over the rider, dark (facings 4-7 last frame). death: the canopy collapses, the neck falls, still. |
| 8 | Machine rules | | No boxes, no single eye. No legs, with one borderline read (finding 1). |
| 9 | Horns | | none. |
| 10 | Team | | 106-162 px per facing on the deck plates (p1 last row). Reads well. |
| 11 | Doc | | Table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) Fallen head reads close to a clawed limb. `throne_sled_death.png` facings 5 and 6, f4-f5: the fallen neck and head lie toward the camera below the coil. The bronze fang tips at the end make it read like a clawed limb hanging from the disc. It is a single trunk, so it does not read as legs. Turning the head on its side or shutting the jaw would remove the claw read. See `throne_sled_zoom1x.png` tiles 1-2.
2. (note) The seated Hierarch stays upright in the death last frames (`throne_sled_comp_p1.png`, death rows). The sled itself ends collapsed and still. A slump of the rider would sell the death better.
