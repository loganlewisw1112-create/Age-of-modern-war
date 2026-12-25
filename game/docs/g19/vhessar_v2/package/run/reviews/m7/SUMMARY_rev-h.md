# SUMMARY rev-h (M7: throne_sled, sentinel_obelisk)

| unit | verdict | REJECT | notes | verifier | file |
|---|---|---|---|---|---|
| throne_sled | **REJECT** | 1 | 9 | PASS (179) | reviews/m7/throne_sled.md |
| sentinel_obelisk | **ACCEPT with notes** | 0 | 6 | PASS (201) | reviews/m7/sentinel_obelisk.md |

**REJECT (throne_sled #1): lattice hidden in facing 5 (back).**
- Affected sets: idle, move, sun_disc (including the k1 wind-up), aura_ward and disrupted.
- At 1x and at @2x, no crystal or cage is visible behind the rear vault lames and backrest. Only 3-6 green arc pixels show.
- This breaks hard rule 2 ("clearly visible from every facing") and is hunt item (c).
- ritual_stage f5 shows the lattice once it rises, so raising the lattice or cutting the rear lames/backrest at f5 would fix it.
- Crops: rev-h/V_01 (f5), V_02, V_03, V_08, V_13 (lower), V_11 (top).

Strongest notes:
- **throne_sled, single-eye risk:** the rider's face at f4/f6 reads as one dark eye-spot on a green blob.
- **throne_sled, rider read:** the circlet is not legible at 1x, and the rider is a lighter, more saturated green than the concept.
- **throne_sled, move and disrupted:** move is nearly identical to idle at 1x; disrupted plate sag is barely visible.
- **sentinel_obelisk, plant k4:** the in-flight stakes briefly read as struts under the pylons.
- **sentinel_obelisk, team colour:** thin at f4 (8-9 px).
- **sentinel_obelisk, sigil:** reads as an eye glyph at @2x.

Method:
- Own PIL crops (NEAREST) on a mid terrain background, all built and all viewed (24 composite images, `reviews/m7/rev-h/V_*.png`).
- Coverage: frames 0/mid/last x4 in all 8 facings for the sets not otherwise covered; every frame x3 in all 8 facings for plant, aa_fire, uproot, disrupted and death (sentinel) and sun_disc, disrupted and death (throne); @2x x2 at f1/3/5 for the attack and signature sets.
- Pixel stats (team px per facing, red/grey counts, isolated specks) came from `rev-h/mk.py S`.
- Deviation: the frames 0/mid/last of the 8 every-frame sets were judged at x3, not in separate x4 crops. This saved the call budget.
- Caveat: `evidence/<id>/build.log` (12-10 23:59) is what verify_v2 reads. I did not confirm that it is the fresh M7 run, which the s8 handoff flagged.
