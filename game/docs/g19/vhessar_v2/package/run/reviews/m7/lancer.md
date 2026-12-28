**Verdict: ACCEPT with notes**

Reviewer rev-g (M7, independent). Sheets reviewed: `docs/g18/vhessar_v2/lancer/` (23:32-23:37 build) against `sheets/lancer_v3_concept.png` (approved 22:55).
Verifier re-run: `reviews/m7/lancer-verify.log` -> `VERIFY lancer PASS checks=179`.
Crops (team colour tinted RED on purpose for contrast; terrain-tone background; NEAREST): `/home/claude/vh18/v2/reviews/m7/rev-g/`.

What I looked for and found (hunt list):
- (a) legs/struts/feet: none. Plates float over a broken venom field ring in all 8 facings and all sets; no narrow vertical element reaches the ring except finding 4 (corona blade, not a leg). Shield X-wall plates are broad bronze-edged plates, not bars (`lancer_shield_2x_r3.png`).
- (b) single eye / Machine look: no round eye; lattice is a strut cage with crystal nodes; palette black-green + bronze + venom green; verifier grey check PASS; contact sheet clearly unlike the grey Machine brute/spider. See finding 5 for a red-team caveat.
- (c) lattice washout/hidden: reads as a cage at @2x everywhere, but is mostly occluded in facings 4 and 6 (finding 1).
- (d) toy look: no. Asymmetric, sharp shard silhouette, heavy cannon with 5 coils, 4-tube missile battery, twin turret, cold glow. Plates are flat-shaded but that matches the approved sheet.
- (e) loose specks: none. Connected-component scan: 0 isolated dark 1-3 px specks in every set/frame/facing; only intended green EMP sparks in disrupted (<= 3 per frame) and missile/beam FX.
- (f) wind-ups: beam_fire f1 (muzzle charge, arcs, plates shift) - brief (finding 3); overcharge_lance f1-f3 (rise, blade corona, charge orb grows) - clear.
- (g) team colour: min team-mask px per facing over every frame: idle [141,50,47,45,35,70,86,106], shield_tilt facing 4 lowest at 13; enamel bands read in all 8 facings in my red-tint crops.
- (h) faithful to v3 sheet: yes - wing shards with sigils, mandible plates round the ion cannon, missile battery left shoulder, turret rear right, tail spine chevrons, dorsal blade, team bands on prow/flanks/dorsal/tail; overcharge corona and X shield wall as on panels 3/4. Sigil and runes legible at @2x (`lancer_idle_2x_f0_rows.png`).
- Death: fields fail, plates fall and scatter flat on the ground, lattice dark; last two frames equal (`lancer_death_all_1x4_a/b.png`).

Findings
1. (note) idle/move, all frames, facings 4 and 6: the big sigil plate occludes the lattice. Embedded bright-green lattice pixels at 1x idle f0: facing 4 = 85, facing 6 = 62 vs 180-228 in facings 0-3. Game-size read: green arcs and flecks around the sigil plate, the faceted cage does not read; rear facing 5 still shows it. Hard rule 2 wants it "clearly visible from every facing" - borderline, not a reject. Crops: `/home/claude/vh18/v2/reviews/m7/rev-g/lancer_idle_1x4_b.png`, `/home/claude/vh18/v2/reviews/m7/rev-g/lancer_idle_2x_f0_rows.png`.
2. (note) shield_tilt f2-f3, facing 1 (front): lattice reduced to a few specks behind the X wall. Intended by MQ3 (close to defend); the concept panel 4 still shows the lattice glowing through the X. Crop: `/home/claude/vh18/v2/reviews/m7/rev-g/lancer_shield_tilt_1x4_a.png`.
3. (note) beam_fire: the wind-up is a single frame (f1 = 100 ms at 10 fps): muzzle charge ball + arcs, lower flank shard shifts. Visible at @2x, brief at 1x. Optional: hold f1 for 2 ticks. Crops: `/home/claude/vh18/v2/reviews/m7/rev-g/lancer_beam_fire_2x_r3_windup.png`, `/home/claude/vh18/v2/reviews/m7/rev-g/lancer_beam_fire_2x_f135.png`.
4. (note) overcharge_lance f3-f6, facings 3/7 (also 4/6): the lower corona blade tip comes within 4 px (1x) of the ground pivot line and overlaps the back edge of the field ring on screen. The matching upper blade makes it read as a corona star, not a leg; builder's 3D clearance >= 1.29 m. Watch. Crop: `/home/claude/vh18/v2/reviews/m7/rev-g/lancer_overcharge_1x4_r7_f4.png`, `/home/claude/vh18/v2/reviews/m7/rev-g/lancer_overcharge_lance_1x4_b.png`.
5. (note) disrupted f0/f2/f4 (lattice off), facings 4-6: with the lattice dark, two team-enamel hex patches become the brightest centre features; with a red team they read as two red lights in a dark socket. Not a single eye, but the Machine red-eye association is close. Crop: `/home/claude/vh18/v2/reviews/m7/rev-g/lancer_disrupted_2x_r5.png`, `/home/claude/vh18/v2/reviews/m7/rev-g/lancer_disrupted_all_1x4_b.png`.
6. (note) disrupted: the sag brings the lowest plate below the pivot line in side views (-7 px) and the ring blinks off on dark frames, so the hover gap reads weaker; doc gives 0.61 m 3D clearance. Within the brief ("sag but still float"). Crop: `/home/claude/vh18/v2/reviews/m7/rev-g/lancer_disrupted_all_1x4_a.png`.
7. (note) Doc truth: sets/frames/fps/cell/pivot in `lancer.md` match the manifest; idle has 6 frames vs shot-list min 4 (OK); size 12.6 m shot list vs 13.0 m model, stated in the doc. Contact sheet: ~7x trooper length, far larger than the Machine brute.
