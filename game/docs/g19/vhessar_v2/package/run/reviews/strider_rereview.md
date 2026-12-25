# M5 re-review: strider (reviewer rev-c, independent)

**Verdict: ACCEPT (with notes)**. The rev-a REJECT (finding 1: the two-fang prow splays into a Y that reads as legs with bronze feet) is resolved. No new defect is bad enough to reject.

Method: own crops from the current sheets (timestamps 18:56-19:01), built with `revc_comp.py`, PIL NEAREST. I did not use the fixer's report or `strider_fix_compare.png`.
Verifier re-run: `strider-rereview-verify.log` = `VERIFY strider PASS checks=201`.
Fixer change confirmed in `tools/art/g18_vh2_strider.gd`: `fang: 0.0` in idle, disrupted and death. Disrupted and death keep the head level ("prow shut"). The fangs open only in blade_cut f0-f2.

Crops (all under `/home/claude/vh18/v2/reviews/m5/`):
- 1x at 4x, 8 facings, frames 0/mid/last: `revc_strider_{idle,stride,blade_cut,pulse_lance,phase_dash,light_guard,disrupted,death}.png`
- 1x at 4x, every frame, facings 0,1,2,5: `revc_strider_disrupted_all_a.png`, `revc_strider_death_all_a.png`
- @2x at 4x, facings 1-2, f0/f3/f4/f5 (disrupted above death): `revc_strider_z_dd_2x.png`
- @2x at 2x, every frame, facings 1 and 3: `revc_strider_2x_{blade_cut,pulse_lance,phase_dash}.png`

| # | Item | Looked for | Found |
|---|---|---|---|
| a | Legs/feet/toes (item 8) | Y prow, splayed prongs, bronze "feet" under an upright body, toe-like prow ends. Checked all 8 sets, all facings, every frame of disrupted and death for facings 0,1,2,5 | None. In disrupted and death facing 1 f2-f5 the head at the bottom is now one closed, tapered bronze snout (`revc_strider_z_dd_2x.png`). The prow no longer splits. Facings 0 and 2 no longer show a three-toed end. |
| c | Weapon read | fang/beak still a weapon | blade_cut f0-f1: the fangs scissor open, clearly two blades at 1x and @2x (`revc_strider_2x_blade_cut.png`). Elsewhere the prow is a shut, hooked bronze wedge-beak. pulse_lance: beam with ring ticks out of the prow. phase_dash: afterimages and smear. |
| c | Scary / silhouette / team | lost menace, toy look, missing team colour | No toy look. Same grim black-green, bronze and acid palette as the sheet. Team mask px per facing, minimum over all frames of all sets: 11-40, all 8 facings (thin in facings 0-2, unchanged from rev-a). |
| 1 | Faithful | vs `sheets/strider_v2_concept.png` | Low serpent, bronze prow, hood fins, stinger, pulse lance with shock rings, phase-dash afterimages: all present. |
| 6/7 | Wind-up, defense, disrupted, death | | blade_cut f0-f1 wind-up. pulse_lance f0-f1 rear and extend. phase_dash f0 flare. light_guard holds. disrupted sags and goes dark. death ends flat and still. |
| 9 | Horns | | None. |
| 12 | Verifier | | PASS. |

## Findings
1. (note, deviation judged acceptable) Idle now has `fang: 0.0`, so the prow is shut in idle. stride, pulse_lance and phase_dash have no fang key and also show a shut prow.
   - The approved FRONT and SIDEWIND panels show the two fangs splayed. Outside blade_cut the "two-fang" identity is now a single bronze wedge-beak at 1x (`revc_strider_idle.png` facing 3; `revc_strider_stride.png`).
   - I judge this an acceptable price for removing the leg/hand read (rev-a notes 1-2) and not too far: the SIDE panel's prow is nearly closed too, and the fangs read clearly where they matter (blade_cut).
2. (note) idle, disrupted f0-f1 and death f0-f1, facings 1 and 2: a single dark hood blade sticks out under or beside the mid-body, about 3-5 px at 1x (`revc_strider_z_dd_2x.png` disrupted f0 and death f0).
   - It is single, dark and not bronze-tipped, so it does not read as a leg. Flagged only as a watch item.
3. (note) light_guard facings 3 and 7: seen edge-on, the guard fan is a single thin vertical green line (`revc_strider_light_guard.png`). The guard reads weakly from the side. This predates the fix.
4. (note) Team colour is thin in facings 0-2 (11-23 px). Unchanged; same as rev-a note 4.
