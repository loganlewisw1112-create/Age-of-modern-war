# M5 review: mender (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/mender_v2_concept.png`. Crops: `reviews/m5/mender_comp_p0.png`. Verifier re-run: `reviews/m5/mender-verify.log` = `VERIFY mender PASS checks=157`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | narrow tall priest hood under a cowl, dark layered torn robe, team stole and hem, living staff with a glass seed pod in bone petals, gourds, chevron tail | Tall dark cowl, torn robe, staff with an acid pod head, banded tail (idle 4x, all 8). Matches the sheet. |
| 2 | Scary | | Torn robe and the staff break the outline; hunched predator under the cowl. Not a blob. |
| 3 | Size | 2.84 m | Verifier height check PASS. |
| 4 | Hood flare 1x | | sap_lash f1: the cowl and hood rise with the staff; a narrow priest hood, so the flare is small at 1x (same note as planter). |
| 5 | Fangs/tongue @2x | | sap_lash facing 3 @2x f2-f4: open jaw, red mouth/tongue. |
| 6 | Wind-up | | sap_lash f1 staff raised high, f2 whip coils, f3-f4 lash and spatter, f5 recover. relink f0-f2 raise and plant the staff, then the tether, glyph rings and pulse. |
| 7 | Defense / death | | regrow kneels in light rings and holds. death ends sprawled with the staff down, still. |
| 9 | Horns | | None. The tall cowl is a single point; the staff pod is held, beside the head. |
| 10 | Team | | 16-25 px per facing, present in all 8. |
| 11 | Doc | | Table = manifest. The relink tether shortening (about 2 m in-cell marker instead of the concept's 4.6 m) is documented and flagged as an override in `mender.md`. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) The relink tether is short in the sprite: about 2 m to an in-cell marker (`mender_comp_p0.png` relink facing 3 @2x f4-f7). The doc says so, and the game draws the real tether. Fine as long as the game does.
2. (note) The narrow-hood flare is small at 1x (caste design).
