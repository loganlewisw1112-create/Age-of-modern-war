# M5 review: oracle_speaker (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/oracle_speaker_v2_concept.png`. Crops: `reviews/m5/oracle_speaker_comp_p0.png`. Verifier re-run: `reviews/m5/oracle_speaker-verify.log` = `VERIFY oracle_speaker PASS checks=157`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | Hierarch-caste huge veiled hood with a bone-bead fringe, dark torn robe and mantle, bone pectoral on a bronze chain, crystal mind-shard in the left palm, glowing eyes, team stole and hem, no circlet | Huge dark veiled hood with a bead fringe along the rim (idle 4x facings 3-6), torn robe, acid eye glints, shard glow at the hand. Matches the sheet. |
| 2 | Scary | | The hood dome, tattered robe hem and tail break the outline; dark robe palette as approved. See note 1. |
| 3 | Size | 3.27 m | Verifier height check PASS; the tallest robed caste. |
| 4 | Hood flare 1x | | script_bolt f0-f1 facing 1: the huge hood spreads wide over the head before the bolt (comp @2x row). Reads at 1x as a broad dark hood. |
| 5 | Fangs/tongue @2x | | script_bolt facing 3 @2x f0-f2: open jaw, red mouth. |
| 6 | Wind-up | | script_bolt f0-f1 rear and hood spread, f2 bolt forms, f3 fires with glyph burst, f4 impact mark, f5 recover. ai_link f0-f3 rear and hand rises with glyph rings, f4-f7 tether, marker rings and pulse. |
| 7 | Defense / death | | veil: glyph dome rises and holds. death ends slumped low and still under the hood (comp death row). |
| 9 | Horns | | None. The bead fringe is a row of small even bumps along the hood rim, not a pair of spikes. |
| 10 | Team | | 26-41 px per facing, present in all 8. |
| 11 | Doc | | Table = manifest. The AI-link tether shortening (about 2 m in-cell marker instead of about 5 m) is documented in `oracle_speaker.md`. ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) At 1x the huge hood makes the front facings a rounded dark dome (`oracle_speaker_comp_p0.png` idle facings 0-2). The tail and the tattered hem keep it from a clean blob, and it matches the approved FRONT panel.
2. (note) The AI-link tether is short in the sprite (documented; the game draws the real line).
