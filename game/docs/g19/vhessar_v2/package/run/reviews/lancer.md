# M5 review: lancer (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/lancer_v2r2_concept.png` (r2, the approved one; the rejected r1 was not used). Crops: `reviews/m5/lancer_comp_p0.png`, `_p1.png`, `_p2.png`, `lancer_zoom_dd.png`. Verifier re-run: `reviews/m5/lancer-verify.log` = `VERIFY lancer PASS checks=179`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | r2 war-serpent: blade-plate rings, jagged blade hood, jaw-gun head, bronze stinger tail, black-green alloy | Matches r2: segmented blade-plate body, bronze-tipped stinger tail, fang cannons, fanned blade hood in attacks (p0 beam_fire f1 @2x, p1 overcharge f1). No r1 ziggurat/box traits. |
| 2 | Scary | broken silhouette, predatory, grim palette | Hood fan of jagged blades breaks the outline in every attack frame; dark worn alloy with bronze and acid glow. Not a blob at 1x. |
| 3 | Size | shot list 12.6 m | Idle side facings 3/7 are 14.4 m wide (incl. tail), 11.6 m in facings 0/4. Consistent. |
| 4 | Hood flare | n/a for machine; hood-prow flare before fire | beam_fire facing 3 f0-f1 the blade hood stands up before the beam at f2 (p1). |
| 5 | Sensors/fangs @2x | twin slit sensors, fang emitters | @2x facing 3: bronze fang cannons and open jaw with teeth read; sensors read as small acid slits, not one eye. |
| 6 | Wind-up | | beam_fire f0-f1 rear+flare, f2 beam. overcharge f1-f3 motes converge into the throat, f4 beam. |
| 7 | Defense / disrupted / death | | shield_tilt coils and holds (p2). disrupted: sags, neck down, glow dark. death: topples, lies still (last frames, all 8 facings, p2). |
| 8 | Machine rules | legs, boxes, single eye, esp. disrupted/death | None found. The two bronze prongs at the bottom of disrupted/death facing 1 f3-f5 are the fang cannons of the nose-down head (`lancer_zoom_dd.png`), not legs; the `droop` key folds the hood back along the neck. |
| 9 | Horns | | none. |
| 10 | Team colour | | 24-55 team px per facing (p2 last row, magenta). Present in all 8, but small flecks on the dorsal line. |
| 11 | Doc truth | | `lancer.md` table = manifest (sets, kinds, frames, fps, cell). ORCH defaults flagged (7/8 m beam, no root motion). |
| 12 | Verifier | | PASS. |

## Findings
1. (note) Team colour is weak. `lancer_idle.png` facings 0-2, f0: 24-33 team px as scattered dorsal flecks on a ~12 m hull. It reads in-game only as a speckle. The approved sheet puts team on "enamelled plates and outer hood blades", and the hood is folded at idle. See `lancer_comp_p2.png`, last row. Not a fail: it is present in all 8 facings and passes the verifier.
2. (note) Idle rear is low. `lancer_idle.png` facings 0/3/7: the neck rises only modestly. The approved SIDE panel shows the head about 4 m up. The attack sets do rear fully (`lancer_comp_p1.png`, beam_fire facing 3). Minor.
