# M5 review: sentinel_obelisk (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/sentinel_obelisk_v2_concept.png`. Crops: `reviews/m5/sentinel_obelisk_comp_p0.png`, `_p1.png`, `_p2.png`. Verifier re-run: `reviews/m5/sentinel_obelisk-verify.log` = `VERIFY sentinel_obelisk PASS checks=201`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | coiled base and upright tower, blade-hood crown, jaw-gun head, bronze stinger, flak darts, bulwark venom rings | Idle is the planted tower on a grounded coil (p0 idle 4x, all 8). The crown opens skyward in aa_fire (p1). bulwark_field has the jagged venom rings. plant coils from slither to tower (p0/p1). |
| 2 | Scary | | The crown blades break the silhouette in aa_fire and bulwark_field. Dark alloy, bronze, acid flecks. Not a blob. |
| 3 | Size | | The idle tower is about 7.3-10 m screen height (incl. iso depth of the coil), which matches the sheet's 7.5 m tower. |
| 5 | Sensors @2x | twin slits, fang cannons | aa_fire facing 3 @2x: open jaw with bronze fang cannons; slits are paired acid ticks. No single eye. |
| 6 | Wind-up | | aa_fire f0-f1 the crown spreads and the head turns up, f2-f3 the darts charge, f4 burst, f5 fade. plant is a deploy coil-up over 8 frames. |
| 7 | Defense / disrupted / death | | bulwark_field: rings rise and hold. disrupted: the tower sags over the coil. death: collapses into a still heap, all 8 facings (p2). |
| 8 | Machine rules | | No legs, boxes or single eye in any disrupted/death last frame (p1/p2 rows of 8). In disrupted facing 4 the head hangs over in an arch, a single neck, not legs. |
| 9 | Horns | | none (the crown is a ring of many blades, not a paired spike). |
| 10 | Team | | 16-38 px per facing, present in all 8 (p2 last row). |
| 11 | Doc | | Table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) `size_m` 5.6 is the height of the upright front section of the body. The sheet's numbers are 7.5 m to the crown and 15 m along the body. The sprite matches the sheet. The shot-list number is a different measure, not a defect. The doc could say which measure 5.6 is.
2. (note) Team colour is small flecks on the coil (16 px in facing 1). Present in all 8 facings.
