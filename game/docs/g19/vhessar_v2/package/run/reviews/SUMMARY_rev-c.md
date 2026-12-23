# M5 re-review summary: rev-c

| Unit | Prior (rev-a) | rev-c verdict | Findings | Verifier | File |
|---|---|---|---|---|---|
| strider | REJECT (prow Y read as legs) | **ACCEPT** (with notes) | 4 notes, 0 blocking | PASS checks=201 | `strider_rereview.md` |
| saboteur | REJECT (horns) | **REJECT** | 1 blocking + 5 notes | PASS checks=157 | `saboteur_rereview.md` |

## REJECT findings
**saboteur #1: horns read on the head in crouch_hide** (`saboteur_crouch_hide.png`, f2-f3, the held final pose; facings 3-6; f1 already in facings 5-6).
- **Facings 5 and 6:** a pale curved spike rises about 5 px at 1x from the top of the hunched cowl, with no arm visible, and reads as a goat-like horn.
- **Facing 4:** two pale-tipped dark nubs stand side by side on top of the cowl, a paired upright head spike.
- **Facing 3:** a pale spike juts up from the snout top (borderline).
- **Why:** item 9 and SPEC Q10. `hold_last: true` keeps this pose on screen the whole time the unit hides. The fix covered plant_charge and knife only; crouch_hide was not touched.
- **How to see:** `revc_sab_crouch_heads_1x.png`, `revc_sab_crouch_2x.png`, `revc_sab_crouch_all_1x.png`, `revc_sab_backview_compare_1x6.png`.
- **Fix direction (not applied):** in `P.hide`, tuck the knife low with the blade down, and sink the crown nubs under the cowl.

The originally reported defects are both fixed: strider's prow is shut in disrupted and death, and saboteur's plant_charge f5-f7 and knife f1 heads are clean.
All crops are mine (`revc_*.png`, built with `revc_comp.py`). No fixer images were used.
