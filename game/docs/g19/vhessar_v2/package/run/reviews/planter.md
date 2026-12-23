# M5 review: planter (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/planter_v2_concept.png`. Crops: `reviews/m5/planter_comp_p0.png`, `plan_zoom2x.png`. Verifier re-run: `reviews/m5/planter-verify.log` = `VERIFY planter PASS checks=157`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | narrow tall priest hood under a dark cowl, dark robe and torn mantle, team stole and hem, bronze seed vessel with seeds, bronze fang-scale cone, chevron tail | Tall dark cowl, layered torn robe, bronze vessel with acid seeds, bronze cone, banded tail (`plan_zoom2x.png` tiles 1-2). Matches the sheet. |
| 2 | Scary | | Torn robe panels, tall cowl, cone and tail break the outline; dark robe over mamba scales. Not a blob. |
| 3 | Size | 2.85 m | Verifier height check PASS. |
| 4 | Hood flare 1x | | cone_strike f1: the cowl and narrow hood rise as the cone is hauled up. The flare is narrow by design (priest caste), so the change is small at 1x. |
| 5 | Fangs/tongue @2x | | cone_strike f1 facing 3 @2x: open jaw, red tongue (tile 3). |
| 6 | Wind-up | | cone_strike f1 cone overhead, f2 arc, f3-f4 impact with seed-light, f5 recover. plant_seed f0-f1 raise, f2-f4 press to the ground, f5-f7 seed-ground rings spread. |
| 7 | Defense / death | | shroud: cocoon of seed-light, holds. death ends sprawled on the ground, the vessel dropped, still (tiles 4-5). |
| 9 | Horns | | None. The cone raised over the head in cone_strike f1 is a single held object with a hand under it (tile 3). The cowl is a single tall point. |
| 10 | Team | | 13-24 px per facing (stole, hem), present in all 8. |
| 11 | Doc | | Table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) The narrow priest-hood flare changes little at 1x in the cone_strike wind-up. The wind-up reads from the raised cone and open jaw instead. This is consistent with the caste's narrow hood.
