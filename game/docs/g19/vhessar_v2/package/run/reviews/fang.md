# M5 review: fang (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/fang_v2_concept.png`. Crops: `reviews/m5/fang_comp_p0.png`, `fang_zoom1x.png`, `fang_zoom2x.png`. Verifier re-run: `reviews/m5/fang-verify.log` = `VERIFY fang PASS checks=157`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | mamba-green muscular digitigrade, wide war-hood, chevron-banded heavy tail, bronze lamellar pauldron, crossed harness, team war-kilt, fang-glaive with an acid venom channel | All present at 4x idle: the glaive's acid channel and bronze bands, bronze pauldron, black chevrons on the tail, wide hood. Matches the sheet. |
| 2 | Scary | | Glaive and tail break the outline; stooped predator lean; Q7 mamba palette as approved. See note 1. |
| 3 | Size | 2.68 m | Verifier height check passes. Against the 1.8 m trooper the sprite is visibly ~1.5x taller (sheet IN-GAME SCALE matches). |
| 4 | Hood flare 1x | | glaive_combo facing 1 f1: the hood fans wide behind the head before the sweep (`fang_zoom1x.png` tile 2). Reads at 1x. |
| 5 | Fangs/tongue @2x | | glaive_combo facing 3 f1 @2x: open jaw, red mouth, white fang pixels (`fang_zoom2x.png`). The forked tongue is not separable from the red mouth. |
| 6 | Wind-up | | glaive_combo f0-f1 hood flare and glaive cocked, f2 sweep arc, f3 strike-bite. board_leap f0-f1 crouch, f2-f4 airborne overhead, f5-f7 slam ring. |
| 7 | Defense / death | | brace sets the glaive and holds. death ends lying on its back, belly up, still (tiles 5-6). |
| 9 | Horns | | none. |
| 10 | Team | | 10-15 px per facing (war-kilt). Present in all 8. |
| 11 | Doc | | Table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) The bright, rounded torso in the front facings is the closest of the infantry to a "toy" read. `fang_idle.png` facings 1-2 at 1x (`fang_comp_p0.png` idle row): the bright mamba body is rounded. It matches the approved pilot sheet (bright mamba green per Q7), so it is not a defect against the spec. The glaive and the hood flare in attacks carry the threat.
2. (note) The forked tongue does not read at @2x (fangs do). Minor against item 5.
