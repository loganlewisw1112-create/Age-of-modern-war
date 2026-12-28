REJECT

# LOG-01d art2: Dray carrier game sprites, re-review after art1c / art1d / art1e (ad26, independent art director, 2026-12-17)

One blocking finding, and it is narrow: the team colour does not read on facing rows 1 and 5 while a ramp is down, and that covers the
whole loading sequence. Every other ad24 finding is fixed. Everything else on the sheets meets the approved art and the rules.
A pass would read "ART DIRECTOR PASS - OWNER REVIEW PENDING", never owner-approved. No OWNER_REVIEW row was added, because this is a REJECT.

Judged: assets/art/g13_carrier/ (manifest.json; units/a_g13_carrier*.png, 1x, @2x and masks; files dated 22:48 (1x) and 22:49-22:53 (@2x)),
tools/art/g13_carrier_sprites.gd (read the header and the idle12 lines only), RUN/evidence/s2/art1c-*, art1d-*, art1e-*, art1e-sizes.md. I judged them against
docs/g13/carrier/carrier_large.png (approved), ad24's RUN/reviews/s2/LOG-01d-art1.md, CONTRACTS A42 and A44, and MOTION12_CONTRACT.md :47 and :83.
Every crop below comes from the shipped sheets, made with my own scripts in RUN/tmp/ad26/ (panels.py, red.py, idle12.py, plus inline scripts whose
output is in the logs). I touched nothing in assets/.

## Checks rerun (by me, this run)

| Check | Result line | Evidence |
|---|---|---|
| Diff vs approved (A44a) | `DIFF TOTAL cells=18 px_differ=0 (over 1 level: 0)`; every team-band difference shows as `[INFO team band pixels excluded: N src px, all under the exported team mask]` | evidence/s2/ad26-diff.log |
| SIZE | `SIZE 11.24 x 3.80 m target: length off 0.12 m, width off 0.09 m ... tolerance 0.30 m) -> PASS`; lane `... -> PASS` | evidence/s2/ad26-size.log |
| MOTION12_CHECK | `MOTION12_CHECK group=g13_carrier units=1 ok=1 fail=0 walker=0 wheeled=1 tracked=0 spin=0 armed=0` | evidence/s2/ad26-motion.log |
| HD12_CHECK (gate) | `HD12_CHECK group=g13_carrier units=1 ok=1 skip=0 upscaled=0 fail=0` | evidence/s2/ad26-hd-check.log |
| HDMATCH (INFO, A44b) | `HDMATCH main cells=104 worst=0.943`, `states cells=304 worst=0.935`, `layers cells=64 worst=0.556 (bed_0 row 5) median=0.822 under_0.9=59`, which prints `-> FAIL` (INFO only under A44b) | evidence/s2/ad26-hdmatch.log |
| Layers @2x in sync (mine) | `LAYERS_HD centroid offset 1x vs @2x/2: worst=1.64 px` (bed_2 row 7), pixel counts within 12% | evidence/s2/ad26-layers-hd.log |
| Team-mask px per cell, ride, idle12 (mine) | MASKPX / RIDE / MOVEDIFF / IDLE12 lines | evidence/s2/ad26-numbers.log, ad26-idle12.log |
| Lamps (mine) | `LAMPS row 3 ... differ 0`, `row 7 ... differ 0` | evidence/s2/ad26-layers-hd.log |

## Blocking finding

1. **The team colour does not read on rows 1 and 5 while a ramp is down (A44c call: not acceptable).**
   - What: on facing row 1 with ramp A down, and on row 5 with ramp B down, the only team pixels are four specks of about 3 px each on the
     sunk tower stubs. The near gate, which carries the band on the end-on rows, has folded down into the ramp, and the far gate's inner face has no band.
   - Numbers from ad26-numbers.log (MASKPX, row 1 / row 5): ramp_a_1..3 = 14 / 16 / 16 on row 1; ramp_b_1..3 = 14 / 16 / 16 on row 5;
     pallets_1..6 = 12 on row 1; stakes = 14 on row 1; damaged_heavy = 10 and damaged_heavy_empty = 10 on row 1. For comparison, every other cell
     has at least 144 (idle row 1 = 144, row 3 = 244), and ad24 set a bar of about 80 px per row.
   - Why it blocks: pallets_1-6 and stakes are the whole depot loading sequence, and every one of those frames has ramp A down. A carrier facing
     row 1 at a depot therefore shows no readable owner colour for its entire load. ANIM12 rule 2 requires the team mask on every facing row.
   - How to see it: RUN/tmp/ad26/p_ramp15_mask_3x.png (mask in magenta; top-left is ramp_a_3 row 1, second row is ramp_b_3 row 5).
     The upright-gate cells beside them show the full band for comparison.
   - Fix (exporter only, no geometry change):
     - Add the same team band to the inner face of each end gate, so the far gate shows it whenever the near ramp is down. A ramp-edge band also works.
     - Re-export the 1x and @2x sheets and masks, then rerun diff, SIZE, MOTION12, HD12 and MASKPX.
     - Target: at least about 60 mask px on every row of every state.
   - Under A44a, the added band counts as INFO in the diff.

## ad24 findings, one by one

| # | ad24 finding | Now | Proof |
|---|---|---|---|
| 1 | No team colour on rows 1/5; ~28 px elsewhere | FIXED for upright states: bands on both skirts, the near end gate and the tower caps; idle 144-288 px per row, all main frames >= 144. Ramp-down rows 1/5 still thin, see finding 1 above | p_idle_mask_3x.png; ad26-numbers.log MASKPX |
| 2 | Passenger layers do not meet the passenger | FIXED per A42. lash holds only the near-side rings and binders (rows 0/3: 2 parts of 6-8 x 6-7 px), and the far-side ones moved to bed, under the passenger. Row 5 lash_3 = 144 px (was empty). No lash pixel lands on the passenger roof. The far bed binders that show above the old 64x48 APC are behind it at the correct depth; that comes from the old passenger sprite, which A42 rules out of scope. Chains are WP11b's job | z_layer_src_4x.png (magenta = lash, cyan = visible bed); p_pass_s0_3x.png, p_pass_s3_3x.png, z_pass_s3_grid_6x.png; PARTS lines |
| 3 | HD twin of layers stale | FIXED. Every @2x file is newer than its 1x (22:49-22:53 vs 22:48). Layers centroid offset is at most 1.64 px and the pixel counts match. The low layers HDMATCH comes from the tiny parts, so A44b logs it as INFO | ad26-layers-hd.log, ad26-hdmatch.log |
| 4 | damaged_heavy_empty sheds pallets | FIXED. No pallet stack in any of the 8 rows. Loaded damaged_heavy still sheds its pallets | p_dmg_he_3x.png (rows 2, 6), p_dmg_3x.png row 3 vs row 4 |
| 5 | idle12_2 == idle | FIXED. idle12_1 and idle12_2 differ from idle by 2,143-3,435 px. They show the engine shaking the hull up 0.07 m with the beacon on, then down and tilted with it off (centroid 85.45 / 85.85 / 86.0 on row 0): three distinct looks | ad26-idle12.log, p_idle12_r05_3x.png |
| 6 | move12 rows 1/5 still (owner call) | FIXED per A42: the hull rides its suspension. Rows 1/5 top edge goes 29-28-29-29-29-28-29-29, centroid 83.4-84.3 px, two bounces per cycle. The bottom edge stays at 130 (tyres stay on the ground). The ride reads on rows 1 and 5 at 3x and at 2x. Rows 3/7 heave 2 px with the wheels turning under the hull | p_move_r1_3x.png, p_move_r5_3x.png, n_move_r5_2x.png, p_move_r3_3x.png; RIDE lines |
| 7 | lamps_a == lamps_b on rows 3/7 | UNCHANGED (non-blocking, as ad24 had it): still 0 px apart on rows 3 and 7, so direction comes only from the manifest lamp overlay. WP11b must show it | ad26-layers-hd.log LAMPS |
| 8 | crab/spin only at tyres | Accepted by ad24; not re-judged | none |
| 9 | kneel 1 px | Still honest; kneel_0..3 viewed on rows 0 and 1 | p_kneel_3x.png |

## Non-blocking findings (new)

2. **Pixel crawl on the ride frames.**
   - What: move12 and idle12 re-render the whole hull for a 0.07 m (about 0.7 px) heave. Each step changes 1,200-3,500 px out of about 4,500-6,000 (MOVEDIFF).
   - On rows 1/5 the near-gate stripes rearrange and the tower lamp caps swap teal and amber faces between frames
     (n_move_r5_2x.png frames 3 and 7). The manifest says the lamps do not change between move12 frames.
   - It reads as a shimmer on top of the bob. It is acceptable at 1x, but WP11b's in-game capture should confirm it does not look like flicker.
   - If it does, render the ride as a whole-pixel shift of one hull render rather than a re-render at sub-pixel pitch and roll.
3. **Far-side binders above the old APC.** At arms stage 3 on rows 0/2/4/6, the far binder (bed layer, behind) sits just above the old a_apc turret
   at 1x (z_layer_src_4x.png). This is correct depth for a 1.9 m-tall stand-in. It will be hidden by the approved upgraded APC once that import lands, which A42 puts out of scope.
   Note it for the owner.
4. **Layer part sizes match A44 and art1e-sizes.md.** Ring + binder project to 7-8 x 6-7 px at 1x and chocks to 5 x 3-4 px (PARTS lines), which is about 0.4 m
   plus the outline. They are the real size, not enlarged. They read as chunky orange blocks at 3x, but at 1x they are tie-down hardware, not toys.

## Checklist (what passed, viewed by me)

- Idle, all 8 rows (p_idle_3x.png): silhouette, towers, gates, rails, 7 axle lines, outline. Matches the approved carrier_large.png empty view.
- goods_travel, all 8 rows (p_goods_3x.png): 18 pallets, stakes and rail up, strap over the load, gates shut; matches the approved goods view.
- Damage (p_dmg_3x.png):
  - damaged_light and damaged_light_goods: scorches and a flat tyre.
  - damaged_heavy: kinked ramp, flame, smoke, snapped stub, fallen head, shed pallets.
  - Consistent across rows 0/1/2/6.
- Ramps (p_ramp03_3x.png, p_ramp15_3x.png): each ramp lowers at its own end. Towers are sunk in the ramp states. No part of a load crosses a closed gate.
- Passenger stack (p_pass_s0/s3_3x.png): the APC lies along the deck in all 8 rows. The chocks sit in the wheel paths, and the arms rise from stage 0 to stage 3.

## Evidence I made and opened
RUN/tmp/ad26/:
- Opened: p_idle_3x.png, p_idle_mask_3x.png, p_move_r1_3x.png, p_move_r3_3x.png, p_move_r5_3x.png, n_move_r5_2x.png,
  p_idle12_r05_3x.png, p_kneel_3x.png, p_goods_3x.png, p_dmg_3x.png, p_dmg_he_3x.png, p_ramp15_mask_3x.png, p_pass_s0_3x.png, p_pass_s3_3x.png,
  z_pass_s3_grid_6x.png, z_layer_src_4x.png, approved_large_half.png (docs/g13/carrier/carrier_large.png at half size).
- Made but not opened: p_layers_alone_3x.png, p_mask_states_3x.png, p_ramp03_3x.png, p_ramp15_3x.png, p_idle12_3x.png, n_move_r1_2x.png,
  strip/a_g13_carrier_motion.png. These are covered only by the numbers.
- Logs: RUN/evidence/s2/ad26-diff.log (+ .out), ad26-size.log, ad26-motion.log, ad26-hd-check.log, ad26-hdmatch.log, ad26-numbers.log,
  ad26-idle12.log, ad26-lamps.log (its colour thresholds missed the lamp palette, so it holds no result), ad26-layers-hd.log.

## NOT VERIFIED
- The in-game look: the chains WP11b draws from tie_points, the lamp overlay, and the shimmer at game zoom.
- The @2x sheets were checked by numbers only (HD12, HDMATCH, centroid), not viewed.
- Viewed only on rows 0 and 1: kneel. Viewed only on rows 0/1/2/6: the damaged_light and damaged_light_goods rows.
- Not viewed: the towers_* and arms_0-2 frames on their own (only through MASKPX and the stage 0/3 composites), and the crab and spin frames.
- Not compared, because the sprites never draw the game APC: the approved carrier_damage.png, carrier_goods.png and sequence sheets.
