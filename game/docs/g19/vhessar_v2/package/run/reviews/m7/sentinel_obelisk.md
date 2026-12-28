**Verdict: ACCEPT with notes**

Reviewer: rev-h (independent, M7). Unit: sentinel_obelisk (v3, hovering anti-air tower). Judged against the approved `sheets/sentinel_obelisk_v3_concept.png` (owner "approved", 23:07), REVIEW_BRIEF checklist, and BUILDER_BRIEF_M7 hard rules 1-9.
Verifier (own re-run): `reviews/m7/sentinel_obelisk-verify.log`: `VERIFY sentinel_obelisk PASS checks=201`.
Crops (all viewed): `reviews/m7/rev-h/V_11 (lower), V_16..V_24*.png`. The source pages are `A_SO_*` (x4, frames 0/mid/last, all 8 facings, for idle, move and bulwark_field), `C_SO_*` (x3, every frame, all 8 facings, for plant, aa_fire, uproot, disrupted and death), and `B_SO_*` (@2x x2, f1/3/5, every frame of aa_fire and plant).

## Findings
1. (note) **Stakes and fangs (hunt a).**
   - plant k4: the field-spikes in flight pass directly under the pylon bottoms. For that one frame at 1x they read as thin struts between the body and the ground at f1, f2 and f7. From k5 they sit in the anchor ring, clear of the body.
   - The collar "glass fangs" hang 2-4 px below the tower bottom in planted frames (plant k5-7, aa_fire, bulwark_field, uproot k0). At 1x and @2x they read as small green drips or teeth, not feet. No knee or foot shape and no ground contact.
   - Not legs.
   - Crops: `V_18_SO_C_plant1.png` (f1, f2 k4), `V_11_X2_TSdis2_SOplant2.png` (f7 k4), `V_19_SO_C_aa.png` (f2), `V_24_SO_B_plant.png`.
2. (note) **Edge-on vertical plates (hunt a).**
   - idle/move f6 and f7: a dark edge-on pylon at front centre-bottom, with the white team shard at its foot, gives a faint "boot" silhouette.
   - idle f1: the lower outline splits into two lobes.
   - Weak; judged not legs at 1x.
   - Crop: `V_16_SO_A_idle_move.png` (f1, f6, f7).
3. (note) **Team colour thin at f4 (hunt i).**
   - Present in all 8 facings in every set.
   - f4 (rear diagonal) has only 8-9 team-mask px in idle, uproot and death, and 13-27 elsewhere.
   - Front f1 has 52-60, back f5 34-41, and the sides f3/f7 at least 21, so front/side/back (rule 7) are met.
   - The concept's enamel bands on the front-left and rear-right pylons are small at 1x.
   - Crop: `V_16` (f4).
4. (note) **Hover read (rule 1).**
   - In the hover sets the lowest plate sits at about the rear rim of the thin dashed glow disc. There is no darker cast shadow, so the 1.1 m gap reads but weakly at 1x.
   - In disrupted k0/k2/k4 the disc is absent entirely.
   - Crops: `V_16`, `V_20_SO_C_uproot1_dis.png` (disrupted).
5. (note) **Sigil reads as an eye glyph at @2x (hunt b).**
   - The bronze coiled-serpent sigil on the front-right/rear-left pylon reads at @2x as an almond-with-pupil "eye" symbol.
   - It is unlit bronze inlay and is not red or orange, so it is not a Machine eye. It is invisible at 1x.
   - Crops: `V_23_SO_B_aa.png` (f3), `V_24` (f3).
6. (note) **Loose specks (hunt g).**
   - A fixed 1-px speck at cell (58,125), under the tower in facing 6, appears in plant k4-7, aa_fire k0 and uproot k0. It looks like a stake fragment.
   - The other isolated pixels (aa_fire 16, mostly f5 k5) are flak sparks.
   - Minor at 1x.

## Checked and passing (what I looked for)
- **Legs, wheels, feet:** none in any facing or frame, including disrupted (the plates splay and tilt but hang free) and death (the pylons fall flat and scatter).
- **Single eye, Machine look (b):** none. Palette is black-green and bronze. The grey pixels (about 2%) are the white team placeholder. No red eye light.
- **Lattice (c):** green faceted core visible through the pylon gap in all 8 facings in every live set. It flares in the aa_fire k1 wind-up and goes dark in death.
- **Wind-up (h):** aa_fire k0 is a half lock; k1 has the lattice flare and charge orb, visible at 1x and @2x; missiles and flak fire at k2-4. plant flares on landing. bulwark_field plays into the hex wall and holds.
- **Weapons:** the 6-tube and 4-tube missile pods with bronze caps, and the rotary flak pods, read at @2x. Missiles leave the tubes as dark bodies with bronze tips (`V_23`).
- **Plates:** 4 tall pylons, a 3-shard capstone and the collar read as separate shards with green gaps.
- **Toy look (f):** no. Tall, spiked, asymmetric pods, dark palette.
- **Faithfulness (j):** matches the v3 sheet: 4 diagonal pylons round an upright lattice, capstone, missile pod front-left and rear-right, flak on the other two, the planted tower with 6 stakes in a ring, and the hex field wall.
- **Doc truth:** `sentinel_obelisk.md` sets table matches the manifest (4/8/8/6/6/4/6/6).
- **Verifier:** PASS. The build-log provenance caveat is the same as for throne_sled.
