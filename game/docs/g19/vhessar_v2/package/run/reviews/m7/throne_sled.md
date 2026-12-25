**Verdict: REJECT**

Reviewer: rev-h (independent, M7). Unit: throne_sled (v3, hovering command dais). Judged against the approved `sheets/throne_sled_v3_concept.png` (owner "approved", 23:07), REVIEW_BRIEF checklist, and BUILDER_BRIEF_M7 hard rules 1-9.
Verifier (own re-run): `reviews/m7/throne_sled-verify.log`: `VERIFY throne_sled PASS checks=179`.
Crops (all built with PIL, NEAREST, on a mid terrain background (104,98,80), and all viewed): `reviews/m7/rev-h/V_01..V_15*.png`. The source pages are `A_*` (x4, frames 0/mid/last, all 8 facings), `C_*` (x3, every frame, all 8 facings), and `B_*` (@2x sheet x2, facings 1/3/5, every frame). Facing convention seen on the sheets: f1 = front (lattice and rider toward camera), f5 = back (sigil backrest), f3/f7 = sides.
Method deviation: for sun_disc, disrupted and death, the frames 0/mid/last were judged in the every-frame x3 crops, not in separate x4 crops. This kept the call budget for viewing every crop.

## Findings
1. (REJECT) **Lattice hidden in facing 5 (back) (hard rule 2, hunt c).**
   - Where: idle k0-3, move k0-7, sun_disc k0-5 (including the k1 wind-up), aura_ward k0-3 and disrupted k0-5, all at f5.
   - At 1x the crystal lattice is fully behind the rear vault lames and the backrest. All that shows is 3-6 scattered green pixels (arc wisps and turret glow) to the right of the backrest. Nothing reads as a multi-faceted crystal or a strut cage.
   - At @2x (sun_disc f5, all frames) the faceted crystal and the icosahedral cage are still not visible, only thin arc lines. So from the back the unit has no visible AI mind, and the attack wind-up's lattice flare cannot be seen.
   - Only ritual_stage k2-6 at f5 shows it, because the lattice rises there.
   - Rule 2 requires the lattice "clearly visible from every facing". f4 and f6 pass (lattice visible at left and right); f5 fails.
   - Crops: `rev-h/V_01_TS_A_idle.png` (f5 row), `V_02_TS_A_move.png` (f5), `V_03_TS_A_aura.png` (f5), `V_08_TS_C_sun3.png` (f5 rows), `V_13_X4_TSdeath2_Bsun2.png` (lower half, sun_disc@2x f5), `V_11_X2_TSdis2_SOplant2.png` (disrupted f5).
   - Game-size read: from behind it is a dark plate stack with a sigil and a green rider. Lowering the backrest/rear lames at f5 or raising the lattice (as ritual_stage already does) would expose it.
2. (note) **Rider face reads as a single dark eye-spot at f4 and f6 (hunt b).**
   - Where: f4 and f6 in idle, move, sun_disc, disrupted, and death k0.
   - The Hierarch's hood opening renders as one dark vertical oval in a bright green blob. At 1x x3/x4 it reads like a one-eyed green head.
   - It is the rider, not the machine, and it is not red or orange, so it is not a Machine-faction eye. Still, it is the strongest "single eye" read on the unit.
   - Crops: `V_01` (f4, f6), `V_10_TS_C_dis1.png` (f4), `V_11` (disrupted f6), `V_12_TS_C_death1.png` (f4 k0).
3. (note) **Hierarch read (hunt e/f).**
   - At @2x (f1, f3) the rider reads as a light, saturated green serpent head with a red tongue inside a dark cowl. The hood reads.
   - The bronze circlet is not legible at 1x and is only a faint bronze band at @2x.
   - The rider is noticeably lighter and more saturated green than the concept's armoured rider, a mild toy risk against the dark plates.
   - No horns or paired upward spikes on him in any facing or frame.
   - Crops: `V_14_TS_B_sun1.png` (f1, f3), `V_15_TS_B_ritual1.png` (f1, f3). The builder flagged the same issue (s8 handoff).
4. (note) **Canopy (hunt d).**
   - The vault reads as a segmented, bronze-rimmed scale-lame shell with two hooked fang shards on the lip, not as palm fronds.
   - At f3 and f7, seen side-on, the 5-lame arc reads a little like a scalloped parasol over the seat.
   - This matches the approved concept's side and 3/4 views, so it is not a defect.
   - Crops: `V_01` (f3, f7), `V_04_TS_A_ritual1.png` (f3).
5. (note) **Wind-up (hunt h) is present but subtle at 1x.**
   - sun_disc k1 versus k0: the lattice brightens and a charge orb appears. The vault fan-open barely changes the 1x silhouette.
   - At @2x k1 the flared lattice and the orb are clear. The lance and both turrets fire at k2-3.
   - Crops: `V_06/07/08_TS_C_sun*.png`, `V_14`.
6. (note) **move ≈ idle at 1x.** The doc's "nose down, vault tucked, rear plates stream" is hardly visible in frames 0/4/7 in any facing. Crop: `V_02_TS_A_move.png`.
7. (note) **disrupted.**
   - The field flicker and the lattice stutter read.
   - The plates "drift apart and sag" is barely visible at 1x.
   - In k0/k2/k4 the ground ring is absent, so in those frames there is no ground reference under a floating unit.
   - Crops: `V_10`, `V_11`.
8. (note) **Loose specks (hunt g).**
   - Isolated 1-2 px pixels with no neighbour within 3 px, per set: idle 14, move 39, sun_disc 23, ritual_stage 48, aura_ward 26, disrupted 0, death 0.
   - All sit on or near the dashed field ring and arcs. At 1x they read as ring sparks, not dirt.
9. (note) **Team colour (hunt i).**
   - Present in all 8 facings in every set: the minimum is 64-180 team-mask px per cell, and the weakest is f5 in aura_ward (64).
   - It renders as the white mask placeholder on the vault lames, deck plates and prow, and reads strongly.
10. (note) **Death.**
    - The plates drop and scatter, the lattice goes dark from k2, and the rider lies among the plates. It ends still (k4 = k5).
    - In f5 and f7 the last frames show one or two fallen shards standing upright in a V, away from the rider. They do not read as horns.
    - Crops: `V_12`, `V_13` (top).

## Checked and passing (what I looked for)
- **Hover (rule 1):** no part touches the ground in live sets; there is a dashed venom ring under every live frame. No legs, wheels, tracks or feet in any facing or frame, including disrupted and death.
- **Boxes (b):** none.
- **Palette:** black-green and bronze, venom-green light. No Machine greys (the grey pixels are the white team placeholder). Red pixels are only the rider's tongue (13-63 px per set).
- **Plates (rule 3):** 6 deck plates, keel, vault lames and backrest read as separate faceted shards with gaps and arcs. Not confetti.
- **Weapons:** the two twin-barrel turrets and the ion lance read at @2x (`V_14` f3).
- **Faction marks:** the coiled-serpent sigil on the top lame and the backrest, and the rune inlays, read at @2x (`V_09` lower, `V_14`).
- **Faithfulness (j):** matches the v3 sheet: dais of separated plates, prow lattice, seated hooded rider under a lame vault, turrets front-left and rear-right, ritual ring arena, aura dome of meridians.
- **Doc truth:** `throne_sled.md` sets table frame counts match the manifest (4/8/6/8/4/6/6).
- **Verifier:** PASS. `evidence/throne_sled/build.log` is dated 12-10 23:59 and contains the sheet-run marker. I did not confirm that this file is the fresh M7 run. The s8 handoff says it was stale.
