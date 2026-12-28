# M5 review: levy (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/levy_v2_concept.png`. Crops: `reviews/m5/levy_comp_p0.png`, `levy_zoom.png` (@2x x3). Verifier re-run: `reviews/m5/levy-verify.log` = `VERIFY levy PASS checks=157`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | leanest caste, ragged frill, no hood, long whip tail, bone-tipped spear, small hide buckler with bronze boss, team rags | Spear with bone head, round hide buckler on the arm, long tail, lean hunch (`levy_zoom.png` tiles 1-2). Matches the sheet. |
| 2 | Scary | | Lean predatory lope, long tail, spear; approved mamba palette. Not a blob. |
| 3 | Size | 2.29 m | Verifier height check PASS; taller than the trooper. |
| 4 | Bristling frill | | spear_jab f1 / swarm_rush: jaws wide; the frill is only a few px at 1x (same as thrall). |
| 5 | Fangs @2x | | spear_jab facing 3 @2x f1: open red jaw with fangs (tile 4). The tongue is not separable. |
| 6 | Wind-up | | spear_jab f0-f1 spear drawn back, jaw opens, f2-f3 lunge with streak and spark. swarm_rush is a sprint loop with shriek arcs at the spear tip (tile 3); no impact frame, so no wind-up applies. Looping is a flagged ORCH default in `levy.md`. |
| 7 | Defense / death | | huddle crouches behind the buckler and holds. death: the spear flies, the body falls on its back, belly up, still. |
| 9 | Horns | | none. |
| 10 | Team | | 11-17 px per facing, present in all 8. |
| 11 | Doc | | Table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) The frill flare is barely visible at 1x. Same issue as the thrall: the threat reads from the open jaw, not the frill.
2. (note) swarm_rush has no wind-up, because it is a looping sprint. This matches the doc and the concept ("sprints low"). Flagged for ORCH in case the game plays it as a one-shot.
