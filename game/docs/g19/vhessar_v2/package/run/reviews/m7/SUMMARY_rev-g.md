# M7 review summary - rev-g (independent; built none of this)

| Unit | Verdict | REJECT | Notes | Verifier (own re-run) |
|---|---|---|---|---|
| lancer | ACCEPT with notes | 0 | 7 | PASS checks=179 (`lancer-verify.log`) |
| strider | REJECT | 2 | 3 | PASS checks=201 (`strider-verify.log`) |

REJECT findings (strider):
1. blade_cut f0 (facings 3,7) and held f5 (facings 6,7): an edge-blade points straight down under the hull to the ground ring - reads as a single leg/strut at 1x (hunt a, Hard rule 1).
2. light_guard f1-f3 held (facings 3,7): crossed blades seen edge-on form a vertical bar sticking ~8-10 px below the hull - stake/strut read in a held pose.

Coverage gap (budget): strider pulse_lance/phase_dash/@2x attack/full disrupted+death montages were built in `rev-g/` but not inspected by eye; the re-review should cover them.
Method: own PIL crops from the current sheets (team mask tinted red), NEAREST x2-x4; numeric scans for specks, team px per facing, lattice px per facing and hover gap (`rev-g/tools/`).
