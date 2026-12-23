# M5 review: strider (reviewer rev-a)

**Verdict: REJECT** (item 8, machine rule: no legs)

Inputs: `sheets/strider_v2_concept.png`. Crops: `reviews/m5/strider_comp_p0.png`, `_p1.png`, `strider_zoom.png` (@2x), `strider_zoom1x.png` (1x x5). Verifier re-run: `reviews/m5/strider-verify.log` = `VERIFY strider PASS checks=201`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | Lancer-vocabulary skirmish serpent, two-fang bronze blade prow, small blade hood, stinger, pulse lance with shock rings, phase-dash afterimages | Matches: low serpent body, bronze hooked prow, pulse beam with ring ticks (p0 pulse_lance facing 3 @2x f2-f4), afterimage plates in phase_dash. |
| 2 | Scary | broken silhouette | Attacks break the outline (hood fins and prow scissor in blade_cut f2-f3). Idle is a lumpy tube with few blade tips (p0 idle 4x). See note 3. |
| 3 | Size | 7.3 m | Idle side facings 3/7: 8.4 m wide incl. stinger; facings 0/4: 6.9 m. OK. |
| 5 | Sensors/fangs @2x | twin slits, fang prow | Prow fangs read at @2x; brow slits are small acid ticks, never one eye. |
| 6 | Wind-up | | blade_cut f0-f1 hood rises, prow opens, then cut arcs f2-f4. pulse_lance f0-f1 rear, beam f2. phase_dash f0-f1 coil, smear f2-f4. OK. |
| 7 | Defense / disrupted / death | | light_guard flares and holds. disrupted sags; death ends still. |
| 8 | Machine rules | legs, boxes, single eye in every facing/frame | **FAIL**: see finding 1. No boxes; no single eye. |
| 9 | Horns | | none. |
| 10 | Team | | 14-32 team px per facing, all 8 (p1 last row). Thin. |
| 11 | Doc | | `strider.md` table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. **REJECT: legs read in disrupted and death.** `strider_disrupted.png` facing 1, f2-f5, and `strider_death.png` facing 1, f3-f5.
   - **What:** the collapsed body stands up the screen and the head lies nose-down at the bottom. The two-fang bronze prow splays into a Y of two bronze-tipped prongs under the body. At 1x, the silhouette reads as an upright creature on two splayed legs with bronze feet.
   - Same frames, facings 0 and 2: the prow at the end of the body reads as a three-toed clawed foot.
   - **Why:** checklist item 8 says NO legs in ANY facing or frame, and calls out disrupted and death. This is the same class as the earlier "hood blades drooping like legs" defect, here caused by the prow.
   - **How to see:** `reviews/m5/strider_zoom1x.png` (tiles 1-4) and `strider_comp_p1.png` rows "disrupted facing 1" and "death facing 1".
   - **Fix direction (not applied):** in the sag/topple poses, close the prow fangs together (scissor shut) or turn the head on its side, as the lancer's `droop` does for its hood.
   - For comparison, the lancer's nose-down head reads as a tapered snout (`lancer_zoom1x.png`).
2. (note) Idle facing 1 and `stride` facing 1: the open prow seen from the front reads as a clawed hand (`strider_zoom1x.png` tiles 5-6). This matches the approved SIDEWIND panel, so it is not a fail by itself. Closing the prow in the fix for finding 1 would help here too.
3. (note) Idle 1x silhouette is a fairly smooth tube. The blade plates of the 3/4 concept panel are mostly lost at 1x (`strider_comp_p0.png` idle row). Attacks recover the spikes.
4. (note) Team colour is thin: 14-19 px in facings 0-2.
