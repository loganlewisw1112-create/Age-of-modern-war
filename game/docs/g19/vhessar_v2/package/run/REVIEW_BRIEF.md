# G18 Vhessar v2: M5 independent review brief (two-key: you did not build any of this)

You review the v2 sprite sets that the builders made from the owner-approved concept sheets. Report only; do not fix anything.

Bar:
- Done-when 5: 0 REJECT, judged against the spec and the "scary, not toy" checklist below.
- The owner rejected an earlier pass because it "looks like toys". He approved all 22 concept sheets on 2026-12-10 ("those are all fucking great - approved").
- The sprites must be faithful to those sheets and read at game size.

## Inputs (read-only)
- Spec: `/home/claude/loganlewisw1112-create/age-of-modern-war/game/docs/g18/vhessar_v2/SPEC_v2.md`
  (owner answers in section 1, roster in section 2).
- Approved concept sheets: `/home/claude/vh18/v2/sheets/<id>_v2_concept.png`.
  For shedu and lancer use `shedu_v2r2_concept.png` and `lancer_v2r2_concept.png`; the `*_v2_concept.png` for those two are REJECTED earlier versions.
- Frozen shot list: `/home/claude/vh18/v2/shotlists_v2.json`.
- Frozen verifier: `python3 /home/claude/vh18/v2/verify_v2.py <id>`. Re-run it yourself into
  `/home/claude/vh18/v2/reviews/m5/<id>-verify.log`.
- Unit outputs in `/home/claude/loganlewisw1112-create/age-of-modern-war/game/docs/g18/vhessar_v2/<id>/`:
  - `<id>_<set>.png` (1x), `<id>_<set>@2x.png`, masks, `<id>_manifest.json`
  - `<id>_contact.png` (sprites next to the Machine brute, the vault spider and the Human trooper at the same scale)
  - `preview/*.gif`
- Unit docs: `.../vhessar_v2/<id>.md`.
- Builders' evidence: `/home/claude/vh18/v2/evidence/<id>/`.
- For close looks, crop the sheets with Python/PIL into `/home/claude/vh18/v2/reviews/m5/` and Read the crops.
  - Cell layout: rows = 8 facings, columns = frames; the cell size is in the manifest.
  - Enlarge 1x crops with NEAREST (e.g. 4x) to judge what a player sees.
  - Make one crop per unit: 1x idle facings 0-7, plus 1x and @2x of the attack and signature sets at facing 1 and facing 3.

## Checklist (per unit; write what you looked for and what you found, never "looks good")
1. **Faithful:** the sprite is the approved design: silhouette, hood type, weapon, colours, team-cloth placement.
   No redesign, and nothing from the rejected Shedu/Lancer versions.
2. **Scary, not toy:**
   - Silhouette broken by plates, spikes, blades or frills.
   - Predatory proportions.
   - Grim or mamba palette, as on the approved sheet.
   - Not a round, clean, cute blob at 1x.
3. **Size:** against the Human trooper on the contact sheet. It must be consistent with the shot list `size_m` (Vhessar infantry 2.3-3.3 m, much bigger than the 1.8 m trooper).
4. **Hood flare reads at 1x** for hooded castes in attack wind-ups. Thrall castes use the bristling frill instead.
5. **Fangs and tongue read at @2x.** Machines: twin slit sensors or fang emitters instead.
6. **Attack wind-ups:** every attack and signature set has a visible wind-up before the strike or impact.
7. **Kinds:** defense plays into a guard and holds; death ends lying or slumped still. Plus:
   - Beasts: feral reads as wild.
   - Vehicles: disrupted reads as sagging or EMP-dark.
8. **Machines** (lancer, strider, sentinel_obelisk, throne_sled): NO legs, NO boxes, NO single eye in ANY facing or frame.
   Check the disrupted and death sets especially; hood blades drooping like legs was a real earlier defect.
9. **NO horns anywhere:** no paired upward head spikes that read as horns, in any facing.
10. **Team colour** visible in all 8 facings (the verifier counts pixels; you judge whether it reads).
11. **Doc truth:** the unit doc's sets table matches the manifest and what the sheets show. Sizes are not invented.
    ORCH defaults are flagged.
12. **Verifier:** your own re-run prints PASS.

## Verdicts
- **REJECT:** only for real defects against the spec or checklist (a fail on items 1, 2, 8, 9 or 12, or a clear miss on 3-7 or 10).
- **ACCEPT with notes:** minor issues.

Each finding needs file and set/facing/frame, what, why, and how to see it (the crop path).

## Output
- Per unit: `/home/claude/vh18/v2/reviews/m5/<id>.md` (ACCEPT or REJECT + numbered findings).
- Summary table: `/home/claude/vh18/v2/reviews/m5/SUMMARY_<your-id>.md`.
- Board: `python3 /home/claude/vh18/v2/bin/post.py <your-id> orch review <id> '{"verdict":"ACCEPT|REJECT","findings":N,"file":"..."}'`.
  Post a status about every 5 tool calls.
- Rules:
  - Budget per your launch prompt; at 70%, write the summary for what is done, plus a handoff listing the remaining units, and end.
  - No edits outside `/home/claude/vh18/v2/reviews/m5/`. No git. No owner questions.
- Final message: the summary table plus the full list of REJECT findings.
