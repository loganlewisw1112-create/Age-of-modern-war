# M5 review: ummu (reviewer rev-b)

**Verdict: ACCEPT with notes** (0 REJECT findings, 4 notes)

Verifier re-run: `python3 verify_v2.py ummu` -> `VERIFY ummu PASS checks=179` (`ummu-verify.log`).

Evidence (all in `/home/claude/vh18/v2/reviews/m5/`):
- `ummu_revb_comp.png`: the one composite, built by `revb_comp.py ummu`. It holds idle 1x x4 NEAREST in facings 0-7; bite and hatch at 1x (x2 NEAREST) and @2x, facings 1 and 3; feral and death at facing 1.
- View tiles cut from it: `ummu_revb_v1.png` to `ummu_revb_v5.png`.
- Zooms: `ummu_revb_z_bite.png` (@2x bite f0/1/2/5 facing 1 and f1/2 facing 3, x2), `ummu_revb_z_hatch_f6_allfacings.png` (hatch f6 in all 8 facings), `revb_z_curl_heads.png` (row 2: protective_curl f1, row 4: @2x idle head f3).
- Compared against `/home/claude/vh18/v2/sheets/ummu_v2_concept.png`.

## Checklist
| # | Item | Pass | What I looked for / found |
|---|---|---|---|
| 1 | Faithful | yes | Sheet: a bloated near-black green serpent body on three pairs of short pillar legs with white claws; a pale jagged bone keel with flank spines; rows of acid-green egg sacs on both flanks; a radial bone-spine frill crest on the head and neck; a four-section split jaw with a raw gullet; team banner on the hump and team cloth strips on the flanks. Sprite: all present in idle f0-7 (`ummu_revb_v1/v2`). The facing-3 silhouette matches the sheet's SIDE panel closely. |
| 2 | Scary, not toy | yes | The keel spines, frill crest and flank spines break the outline in every facing. A huge low predatory mass with a cavernous jaw. Darkened venom palette, with acid only in the sacs, venom and eyes. Not a clean blob: the hide carries sac clusters and bone everywhere. |
| 3 | Size | yes (note 4) | Contact: the trooper is 39 px @2x. Ummu is about 10x his length and about 5x his height. The opaque side span is 19.2 m (shot list 16.9 m, doc "about 17 m along the body"). |
| 4 | Flare at 1x (crest; no hood for this unit) | yes | bite f1 (facings 1 and 3): the neck coils back, the crest fans fully open, the jaws part. The crest flare reads at 1x x2 (`ummu_revb_v3`). The crest is also flared in hatch f2-f6, feral and protective_curl. |
| 5 | Fangs/tongue @2x | yes | @2x idle facing 3: fang rows top and bottom, a red tongue/gullet in the open jaw, lime venom strings in f1 (`revb_z_curl_heads.png` row 4). bite f1-f2: four jaws split wide with fangs and a red gullet (`ummu_revb_z_bite.png`). |
| 6 | Wind-ups | yes (note 1) | bite: f0 head low, f1 rears with the crest flared and the jaws parting (wind-up), f2 lunge with the jaws split wide and venom, f3-f5 slam shut and recover. hatch: f0-f1 the sacs swell and the head lifts, f2 rears and roars, f3-f7 the sacs burst and hatchlings spill out (facings 0/1/4-7). |
| 7 | Defense / feral / death | yes | protective_curl wraps into a C with the jaws out and the crest flared, then holds the last frame (non-loop). feral: the head thrashes, the jaws snap and fling venom, the crest and spines are flared: wild. death: recoils, the legs buckle, she slumps onto her belly with the head down and lies still (f5-f7). The sac glow fades. |
| 8 | Machine rules | n/a | beast |
| 9 | No horns | yes | The crest is a radial fan of many bone spines with membrane, not a paired upward spike. Checked the head in all 8 idle facings and in bite/feral/death facing 1. Facing 4 (head away) shows a cluster of 5+ spines, not two. |
| 10 | Team colour | yes | Team-mask px in idle f0 per facing: 407/353/471/576/609/437/559/503. The banner and flank strips are visible in all 8 idle tiles. Blue reads strongly on the contact sheet. |
| 11 | Doc truth | yes | The doc sets table (7 sets; frames 4/8/6/8/4/6/8; kinds) matches the manifest and the shot list. CELL 322x200 matches. ORCH defaults are flagged (hatchling landing distance, 5 sacs, banner upright in death, glow fade). |
| 12 | Verifier | yes | PASS, checks=179. |

## Notes (minor)
1. **Venom before the strike** (`ummu_bite.png` f0, facings 0, 1 and 2; `ummu_revb_z_bite.png` top-left tile). A venom spray cluster already hangs about 6 m in front of the closed jaw in frame 0, before the wind-up. f5 is the same, so the FX looks like it is held over for a repeat cycle. Acid-venom px per frame in facing 1 are 39/85/92/13/38/39 (facings 3, 4 and 6 have only about 2 px at f0). The wind-up itself is clear. Clearing the spray from f0 would make the attack start clean.
2. **Hatch hidden in facings 2-3** (`ummu_hatch.png` f3-f7, facings 2 and 3; `ummu_revb_z_hatch_f6_allfacings.png` top row, tiles 3-4). The bursting sacs and the hatchlings are on the far flank, so the side views show only the rear-and-roar plus a few hatchling heads over the back. Facings 0, 1 and 4-7 show the spill clearly. This is acceptable, but the signature reads weakest from the side.
3. **Death jaw glow** (`ummu_death.png` facing 1, f5-f7; `ummu_revb_v5.png` row 3). The lime venom strings in the slack jaw stay bright in the final still frames, while the doc says the eye and sac glow fade to dark.
4. **Size** (`ummu_idle.png` facings 3 and 7). The opaque side span is 19.2 m against `size_m` 16.9 m, about 14% over. This is not a clear miss; it is the biggest beast, as designed. The doc could record the on-screen span.
