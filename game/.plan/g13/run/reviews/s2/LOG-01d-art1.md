REJECT

# LOG-01d art1: Dray carrier game sprites, sheet stage (ad24, independent art director, 2026-12-17)

Marking if passed later: "ART DIRECTOR PASS - OWNER REVIEW PENDING" (never owner-approved). In-game screenshots (WP11b) not judged here.

Judged: assets/art/g13_carrier/ (manifest.json; units/a_g13_carrier.png, _states.png, _layers.png, their @2x and masks; icons/),
RUN/evidence/s2 art1-clip-*, art1-sheet-*, art1c-*.log, art1-diff.log, art1b-diff.log; builder reports RUN/handoff/s2-art1b.json and board
topics art1 / art1c. Against docs/g13/carrier (carrier_large.png, carrier_damage.png, RESEARCH.md sections 2, 3, 9, sheet_numbers.json),
RUN/reviews/s1/LOG-01d-R-art4.md sprite-stage list, RUN/plan/s2.md row ART1, s2-contracts.md D16, docs/g12/ANIM12_CONTRACT.md, MOTION12_CONTRACT.md.
All composites below were built by me from the shipped sheets only (scripts in RUN/tmp/ad24/*.py; nothing in assets/ touched).

## Blocking findings

1. **Team colour missing in facings 1 and 5; too little elsewhere.** units/a_g13_carrier_mask.png and _states_mask.png: every cell in rows 1 and 5
   is empty (main 26 of 104 cells, states 76 of 304; `numeric.py`). Other rows: 28-29 mask px of about 4,500 opaque px (one 1-px line on the near
   skirt, `F_mask_2x.png`). Same-size approved Human A vehicle a_cg_apc: 104-117 px in every row, including its end-on rows; a_apc 25-80 px.
   Why: ANIM12 rule 2 "every new frame is drawn on every facing row ... with its team mask"; a carrier seen end-on in a link has no owner colour.
   Fix: in tools/art/g13_carrier_sprites.gd mask the team stripe on both skirts AND a team band on the end gates/tower caps (both ends), so every
   row carries at least ~80 mask px; re-export 1x and @2x masks for main and states.

2. **Passenger layers do not meet the passenger the game draws.** Composite carrier arms_3 + bed_3 + a_apc idle cell of row (r+4)%8 at
   deck_anchor.travel + lash_3 (`passenger_p4_1x.png`, `passenger_p4_3x_r0-3.png`, `_r4-7.png`, `lash6x_r01..r67.png`, lash px outlined magenta):
   - The game's a_apc is the old G4 sprite (assets/generated/units/a_apc.png, 64x48 cells, pivot 32,31). In row 3 it spans 53 px (about 4.7 m at the
     carrier's scale); the approved sheet carries the upg_models4 APC (7.09 m, carrier_large.png, which fills the deck). On deck it looks like a
     small toy with 2 m+ of empty deck at each end.
   - lash_3 holds 0-34 px per row and no chain runs to any hub: row 3 lash px only at x 59-62 (deck-end ring), APC opaque from x 70;
     row 7 only at x 121-126 (other end); row 5 lash_3 is empty at 1x; row 6 has 2 lash px drawn on the APC roof (cell ~101,69-70).
     Rows 3/7 show rings at one end only. Chains do not meet the wheel hubs; rings sit 8-11 px off the APC.
   - The facing offset is right: with (r+4)%8 the APC lies along the deck in all 8 rows (p0 control: `passenger_p0_*`).
   Why: D16 says the passenger is drawn by the game from its own sprite; the baked layers fit only a vehicle the game does not have.
   Fix (needs an ORCH/owner call, post filed): either (a) import the approved upgraded a_apc sprite at 9.8 px/m before WP11b (the owner's art-import
   item) and re-check this composite, or (b) bake bed/lash per passenger def from that def's own wheel-hub pixels, keyed by def in
   manifest.passenger_layers, and refuse a passenger with no entry. In both cases: render lash with the passenger present so hidden chain pixels are
   dropped and visible chains are drawn from ring to hub on both ends in every row (row 5 must not be empty, no pixel on the roof).

3. **HD twin of the layers sheet is stale.** a_g13_carrier_layers@2x.png written 21:39, 1x layers 21:48 (also states@2x 21:38 vs 1x 21:48).
   Box-downscaled @2x vs 1x alpha IoU: lash_1 row 5 = 0.0 (1x has px, @2x none), lash_3 row 5 = 0.0 (1x empty, @2x bbox 77-109 x 70-105),
   lash_2 row 0 = 0.031, layers median 0.625. Main and states twins agree (worst 0.965 / 0.953). art1c-hd-check.log "ok=1" did not catch it.
   Fix: re-run the exporter's --hd after the last 1x change for states and layers; post a per-sheet IoU (>= 0.95 every cell) as evidence.

4. **damaged_heavy_empty sheds pallets it does not carry.** states frame damaged_heavy_empty, rows 2 and 6 (`D_dmg_r2_3x.png`, `D_dmg_r6_3x.png`):
   the brown shed-pallet stack on the floor is present though the deck is empty. Approved heavy (carrier_damage.png) sheds pallets because it is
   loaded. Fix: drop the floor pallet stack from damaged_heavy_empty in all 8 rows.

## Non-blocking findings

5. idle12: idle12_2 equals idle in all 8 rows (0 px); idle12_1 differs by 14-24 px. The loop is a 2-state blink. ANIM12 row idle12 asks for a live
   machine over 3+ frames. Fix: give idle12_2 its own phase (beacon or tower lamp at a third state).
6. move12 rolls on rows 0, 2, 3, 4, 6, 7: 100-163 px per step; at 12x (`B_wheel_r3_12x.png`) pale lugs/tread bars move round each tyre while the
   rust bogie arms stay fixed (brown px identical across frames). Reads as rolling toward end A. Rows 1 and 5: 0 px (OWNER CALL row, not mine).
   Input for that call: MOTION12 section 2 also asks for the hull to ride on its suspension; a 1 px heave on two frames would be honest and visible
   end-on.
7. lamps_a and lamps_b are pixel-identical in rows 3 and 7 (13-33 px apart elsewhere); direction there comes only from manifest lamps data
   (which does swap red/white). WP11b must draw that overlay; check it in the screenshots.
8. crab_l / crab_r / spin differ from idle by 106-369 px, visible only at the tyres (`G_steer_r0.png`). Matches the approved weak point
   (RESEARCH.md section 9). Accepted. Crab angle is 40 deg in both clips (manifest angle_deg -40/+40): sprite-stage item met.
9. kneel drops the deck 1 px (bbox top 30 -> 31): design is 0.90 -> 0.80 m = 0.1 m. Honest; accepted.

## Checklist (what passed)

- Silhouette at 1x (`A_idle_2x.png`, `scale_2x.png`): towers, gates, deck rails and wheel line read in every row; double-ended, so rows r and r+4
  differ only in lamps, as designed. Facing order matches G12 (art1c board note).
- Size: art1c-size.log "11.24 x 3.80 m target ... -> PASS"; lane 0.19 m a side.
- Diff vs approved cells: art1c-diff.log "DIFF TOTAL cells=18 px_differ=0".
- Ramps both ends (ramp_a_3 lower end, ramp_b_3 other end), towers 4 stages sink (bbox top 31 -> 45), arms rise in arms_0-3.
- Pallets 6 steps fill from end B toward the open end A ramp, 3 across; stakes, strapped, travel with gates shut (`E_goods_r0_2x.png`).
- Damage: light shows 5 scorches and a dark squashed flat tyre (`H_flat_5x.png`); heavy shows kinked ramp A, flame, round smoke, snapped stub,
  fallen head with teal/amber pixels, shed pallets, consistent in 4 rows (`H_heavy_rows_2x.png`). Art4 sprite-stage list: met.
- Outline: 1 px dark outline present on hull in all rows viewed.
- Main/states HD twins match (finding 3 covers layers).

## Evidence I opened
RUN/tmp/ad24/: passenger_p4_3x_r0-3.png, lash6x_r23.png, lash6x_r67.png, A_idle_2x.png, F_mask_2x.png, C_poses_r0_2x.png, G_steer_r0.png,
D_dmg_r2_3x.png, D_dmg_r6_3x.png, H_flat_5x.png, H_heavy_rows_2x.png, E_goods_r0_2x.png, B_roll_r3_5x.png, B_wheel_r3_12x.png;
scripts panels.py, lashzoom.py, numeric.py, panels2-4.py, wheel.py (printed numbers quoted above).
docs/g13/carrier/carrier_large.png, carrier_damage.png. Logs: art1c-diff.log, art1c-size.log, art1c-motion.log, art1c-hd-check.log, art1c-hd-export.log, art1b-diff.log.

## NOT VERIFIED
In-game look (WP11b). Rows 1, 4, 5, 7 poses were checked by numbers, not viewed zoomed. contact 3x sheets were not opened (I built my own crops
from the shipped sheets). The upgraded a_apc sprite does not exist in the repo, so the lash fit against it could not be tested. Night/lamp glow overlay.
