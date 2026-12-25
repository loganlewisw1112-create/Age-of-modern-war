# M5 review: saboteur (reviewer rev-a)

**Verdict: REJECT** (item 9, no horns)

Inputs: `sheets/saboteur_v2_concept.png`. Crops: `reviews/m5/saboteur_comp_p0.png`, `sab_zoom1x.png` (1x x5), `sab_zoom2x.png` (@2x x3). Verifier re-run: `reviews/m5/saboteur-verify.log` = `VERIFY saboteur PASS checks=157`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | sneaking thrall: rag cowl over a ragged frill, rag mantle, arm wraps, satchel of seed charges, curved bone sickle knife, team hem/rags | Dark rag cowl and mantle over a mamba body, satchel, team rags, sneaking crouch (idle 4x). Matches the sheet. |
| 2 | Scary | | Low ambush crouch, tail, dark cowl; approved palette. Not a blob. |
| 3 | Size | 2.27 m | Verifier height check PASS; taller than the trooper. |
| 4 | Bristling frill | | knife f1: jaw open under the cowl; the frill is not visible at 1x (it is under the cowl on the sheet too). |
| 5 | Fangs @2x | | knife facing 3 @2x: open red jaw with fang pixels. |
| 6 | Wind-up | | knife f1 coil with the blade raised, f2-f3 slash arc. plant_charge f0-f4 kneel and set the charge, f5 back off, f6 blast, f7 fade. |
| 7 | Defense / death | | crouch_hide darkens the scales and holds. death ends on its back, still. |
| 9 | Horns | no paired upward head spikes in any facing | **FAIL**: see finding 1. |
| 10 | Team | | 9-23 px per facing, present in all 8. |
| 11 | Doc | | Table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. **REJECT: horns read on the head.** `saboteur_plant_charge.png` f5-f7 in facings 2, 3 and 4, and `saboteur_knife.png` f1 in facing 3.
   - **What:** pale bone spikes stand straight up from the top of the cowled head.
     - plant_charge f6, facings 2 and 3: at 1x they read as a pair of upright horns (`sab_zoom1x.png` tiles 1, 5).
     - At @2x the main one is a curved pale spike rising from the back of the skull like a goat horn (`sab_zoom2x.png` tile 1). knife f1 facing 3 shows the same curved spike (tile 2).
     - From the "shields its head" pose, it is most likely the raised curved bone knife, plus a frill spine poking through the cowl. The source does not matter: at game size it reads as horns on the head.
   - **Why:** checklist item 9 and SPEC Q10 ("a - NO horns"; no paired upward head spikes that read as horns, in any facing). The approved sheet's 2b ACID BLAST pose holds the knife clear of the head.
   - **How to see:** `reviews/m5/sab_zoom1x.png` and `sab_zoom2x.png`, and the plant_charge facing 3 rows in `saboteur_comp_p0.png`, f5-f7.
   - **Fix direction (not applied):** keep the raised knife in front of or beside the head, blade pointing forward or down, not up behind the skull. Trim any frill spine that pokes up through the cowl.
2. (note) The tongue is not separable at @2x.
