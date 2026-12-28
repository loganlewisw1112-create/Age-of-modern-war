# M5 review rev-b: summary (units: bashmu, ummu)

Two-key review: rev-b built none of this work. Both verifiers re-run PASS. 0 REJECT.

| Unit | Verdict | Findings | Verifier (re-run) | Review file | Composite |
|---|---|---|---|---|---|
| bashmu | ACCEPT with notes | 5 notes, 0 reject | PASS checks=245 | `reviews/m5/bashmu.md` | `reviews/m5/bashmu_revb_comp.png` |
| ummu | ACCEPT with notes | 4 notes, 0 reject | PASS checks=179 | `reviews/m5/ummu.md` | `reviews/m5/ummu_revb_comp.png` |

REJECT findings: none.

## Bashmu 1x merged-plate question
Verdict: it reads as an armoured serpent, not speckle or a chip pile.
- At 1x the plates are large tan/stained-bone facets split by dark seams, with a sawtooth dorsal edge and a keel.
- The auger snout, white tusks and spade claws separate cleanly in every idle facing.
- The design is the approved sheet: auger snout, spade forelimbs, ridged bone armour, team hood plates and near-black hide.
- Residual risks (notes only): the plates are a little browner and more camo-like than the sheet's pale bone, and coil_crush at 1x is the busiest set.

## Notes worth an ORCH glance (none blocking)
- **Sizes run over size_m.** Opaque side spans are 14.1-14.3 m for bashmu (size_m 11.9) and 19.2 m for ummu (size_m 16.9). Both are still far bigger than the trooper. The docs could state the on-screen span.
- **ummu bite f0:** the venom spray already hangs in front of the closed jaw in facings 0-2, before the wind-up.
- **ummu hatch:** the hatchlings and burst sacs are hidden on the far flank in facings 2-3.
- **ummu death:** the lime jaw strings stay bright in the final still frames.
- **bashmu:** the tongue is a faint dark sliver at @2x, and the auger tip pokes through the burrow mound in facing 1.

Tools: `reviews/m5/revb_comp.py <id>` builds the composite.
