# UGV Fleet handoff package (Age of Modern War, Human A, G13)

This package holds 9 tracked combat drones, the **UGV Works** factory (8×5 tiles) and the **UGV Bay** garage module (4×5 tiles). It includes the full spec, the research behind it, finished animated pixel art (1x + @2x, with team masks), the generators, a verifier, contact sheets, an animated viewer and draft game data.

**Start here:**
- To look at the art, open `preview/ugv_viewer.html` in a browser (it works offline).
- For the design, read `docs/UGV_FLEET_SPEC.md` (v1 owner-approved; v1.1–v1.3 apply owner notes I14, I15 and I16, logged at the end; the I16 redesign and its drain-time question await owner review).
- To wire it into the game, read `docs/INTEGRATION_GUIDE.md`.

Verification, run on the files in this package: **G13_UGV_VERIFY checks=2293 failures=0**. The full output is in `VERIFY_REPORT.txt`.

## What's inside
| Path | Contents |
|---|---|
| `docs/UGV_FLEET_SPEC.md` | Design spec v1.3: roster, stats, weapons, drone rules (link, EW, swarm, auto-build), upgrades, garage, art list, building detail list. Every rule is traced to an interview answer, research or a flagged default. |
| `docs/UGV_RESEARCH_BRIEF.md` | Research done before planning. Each item is tagged REAL, DEMO or FUTURE, with sources. |
| `docs/INTEGRATION_GUIDE.md` | Where files go in the repo, sheet and manifest formats, how to regenerate, and what still has to be coded. |
| `art/units/<id>/` | One folder per drone (9): sheets per state, @2x, team masks, tier-3 kit overlays (`_ow`, `_oa`) and `<id>_manifest.json`. 612 PNGs. |
| `art/buildings/` | UGV Works: 21 animations. UGV Bay: 17 animations. Each has 1x, @2x and masks, plus `ugv_works_manifest.json` and `ugv_bay_manifest.json`. 152 PNGs. |
| `art/fx/` | 7 effect sheets from spec 5d (interceptor launch and burst, laser beam, loitering-munition launch, APS intercept, 40 mm airburst, relay blink), with 1x, @2x and `ugv_fx_manifest.json`. 28 PNGs. |
| `content/defs_g13_ugv.json` | Draft game data from the spec: 9 units, 9 weapons, 9 production entries, 2 buildings, 30 research entries, link and swarm rules, Stage 8 unlocks. |
| `tools/` | Generators (`g13_ugv_models.gd`, `g13_ugv_sheet.gd`, `g13_ugv_works.gd`, `g13_ugv_fx.gd`, `g13_ugv_preview.gd`), the verifier (`g13_ugv_verify.py`), the contact and viewer builder (`g13_ugv_contact.py`) and the viewer template. |
| `preview/` | `contact_fleet.png` (all 9 drones next to the game's MBT), `contact_<id>.png` (every state of each drone), `contact_buildings.png`, `contact_fx.png`, and `ugv_viewer.html` (drones, Works, Bay and Effects tabs). |
| `review/` | The independent reviewer's reports in order: `REVIEW.md` (first pass), `REVIEW_2.md` (first re-check) and `REVIEW_3.md` (final re-check), each with its verdict on line 1. |
| `VERIFY_REPORT.txt` | Verifier output. |

## The fleet
| id | Name | Hull | Role | States | PNGs |
|---|---|---|---|---|---|
| `a_ugv_h_breaker` | UGV-H Breaker | H | breaker | 10 | 72 |
| `a_ugv_h_picket` | UGV-H Picket | H | picket | 10 | 72 |
| `a_ugv_h_skyward` | UGV-H Skyward | H | skyward | 10 | 72 |
| `a_ugv_l_breaker` | UGV-L Breaker | L | breaker | 9 | 60 |
| `a_ugv_l_picket` | UGV-L Picket | L | picket | 9 | 60 |
| `a_ugv_l_skyward` | UGV-L Skyward | L | skyward | 9 | 60 |
| `a_ugv_m_breaker` | UGV-M Breaker | M | breaker | 10 | 72 |
| `a_ugv_m_picket` | UGV-M Picket | M | picket | 10 | 72 |
| `a_ugv_m_skyward` | UGV-M Skyward | M | skyward | 10 | 72 |

The hulls are **L 1.6 m, M 2.4 m, H 3.5 m**: all far smaller than a tank, per owner rule I14. The verifier checks this against the game's MBT sprite.

## Not in this package
- Gameplay code: link and EW, autonomous mode, swarm bonus, maintain-a-fleet queue, and the Bay abilities. `docs/INTEGRATION_GUIDE.md` section 4 lists them.
- Sound.
- Balance passes against other factions.

Package size: 37.7 MB unzipped.
