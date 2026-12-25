ACCEPT

# LOG-01d art3: Dray carrier game sprites, re-review after art1f / art1g (ad27, art director, 2026-12-17)

ad26's one blocking finding is fixed. Owner colour now reads on rows 1 and 5 through the ramp, loading and stakes states.
The exporter adds a band on the inner face of the stowed far gate and a band across the tip of the lowered ramp.
The diff against the approved art is still 0, and every rerun check passes. This is an ART DIRECTOR PASS. The owner has not approved it yet.

Judged: assets/art/g13_carrier/units/*.png. The 1x files are dated 23:33-23:34. The @2x files are dated 23:37-23:41, so every @2x is newer than its 1x.
I read nothing in assets/ beyond these files and wrote nothing there. Reference points: ad26 LOG-01d-art2.md, CONTRACTS A42/A44, and handoffs s2-art1f/s2-art1g.

## Checks rerun by me (this run)

| Check | Result line | Evidence |
|---|---|---|
| Diff vs approved (A44a) | `DIFF TOTAL cells=18 px_differ=0 (over 1 level: 0)` (team band px reported as `[INFO team band pixels excluded: N src px, all under the exported team mask]`) | evidence/s2/ad27-diff.log, .out |
| SIZE | `SIZE 11.24 x 3.80 m target: length off 0.12 m, width off 0.09 m (...tolerance 0.30 m) -> PASS`; `SIZE lane: ... -> PASS` | evidence/s2/ad27-size.log |
| MOTION12_CHECK | `MOTION12_CHECK group=g13_carrier units=1 ok=1 fail=0 walker=0 wheeled=1 tracked=0 spin=0 armed=0` | evidence/s2/ad27-motion.log |
| HD12_CHECK (gate) | `HD12_CHECK group=g13_carrier units=1 ok=1 skip=0 upscaled=0 fail=0` | evidence/s2/ad27-hd-check.log |
| HDMATCH (INFO, A44b) | `HDMATCH main cells=104 worst=0.943`; `states cells=304 worst=0.935`; `layers cells=64 worst=0.556 (bed_0 row 5) median=0.822 under_0.9=59`; `-> FAIL` (INFO only, same as ad26) | evidence/s2/ad27-hdmatch.log |
| Team mask px per state per row | `MASKPX MIN over all cells (main + states) = 62 at ('states', 'damaged_heavy', 1)`; every ramp/pallets/stakes cell >= 144 (see below) | evidence/s2/ad27-mask.log |
| Team mask on @2x (mine) | about 4x the 1x count in every cell; `HDMASK @2x MIN (364, ('damaged_heavy', 1))` | evidence/s2/ad27-hdmask.log |
| Lamps | `LAMPS lamps_a vs lamps_b differing px per row 0..7: [21, 33, 33, 6, 21, 33, 35, 6] min 6` (was 0 on rows 3/7) | evidence/s2/ad27-lamps.log |
| Tower heads on ride frames (mine) | HEADDIFF lines: 0-36 px per head per consecutive move12 step, rows 1/5 | evidence/s2/ad27-heads.log |

Mask px for the ad26 blocking cells (row 1 / row 5; ad26 values in brackets):

| Cell | Row 1 | Row 5 |
|---|---|---|
| ramp_a_1 / ramp_a_2 / ramp_a_3 | 158 / 304 / 268 (14/16/16) | 372 / 156 / 156 |
| ramp_b_1 / ramp_b_2 / ramp_b_3 | 372 / 156 / 156 | 158 / 304 / 268 (14/16/16) |
| pallets_1..6 | 144 each (12) | 154, 154, 154, 154, 154, 152 |
| stakes | 266 (14) | 154 |
| damaged_heavy / damaged_heavy_empty | 62 / 110 (10 / 10) | 159 / 159 |

## Blocking findings
None.

## ad26 findings, one by one

| # | ad26 finding | Now | How to see it |
|---|---|---|---|
| 1 (blocking) | No readable team colour on rows 1/5 with a ramp down | FIXED. Ramp-down states show a full-width band on the inner face of the far gate (3-4 px tall) and a band across the ramp tip. Pallet frames hide the far band behind the load, which is correct occlusion. Those frames keep the tip band, about 4 x 40 px. The minimum is 144 px in every ramp, pallets and stakes cell. | tmp/ad27/a_r1_full_3x.png (plain and mask pairs, full cell), a_r1_mask_3x.png, a_r5_3x.png |
| 2 (non-blocking) | Lamp caps swap teal/amber between move12 frames; gate stripes shimmer | Lamp lens FIXED: 4 lens px in every frame, no colour swap (ad27-lamps.log LAMPHEAD). Partly left: see note 1 below. | tmp/ad27/a_heads_r1_6x.png, a_heads_r5_6x.png, a_move_heads_5x.png |
| 7 (non-blocking) | lamps_a == lamps_b on rows 3/7 | FIXED: a white strip at one end and a red strip at the other swap between lamps_a and lamps_b, 6 px per row. | tmp/ad27/a_lamps_r37_4x.png (third column = diff) |
| 3, 4 | Far binder above the old APC; real part sizes | Unchanged, still non-blocking. Viewed stage 3 composite on all 8 rows. | tmp/ad27/a_pass_s3_3x.png |

## Non-blocking findings (for WP11b's in-game capture and the owner)

1. **A 1 px collar blinks under the tower heads on move12 rows 1/5.**
   - What: the lens is steady now. On the "up" ride frames, though, a light-grey 1 px strip (3-5 px wide) shows under each head, sometimes with a 1 px dark tick beside it. It shows in 4 of 8 frames (row 1, left head: frames 1, 2, 5, 6).
   - Why: art1f pins the head to the steady frame while the post rides with the hull.
   - Size: HEADDIFF 0-36 px per head per step.
   - The near-gate top stripes still re-arrange from frame to frame (ad26 note 2).
   - Both effects are small at 1x. WP11b's in-game capture should confirm they do not read as flicker.
   - How to see: a_heads_r1_6x.png, top row cells 1-4.
2. **damaged_heavy row 1 has only 62 mask px.**
   - What: the colour sits on the kinked ramp's diagonal tip band plus cap specks.
   - Verdict: this meets ad26's target of about 60, and the stripe is visible. It is a burning wreck state, so I accept it.
   - On @2x the same cell has 364 px.
   - How to see: a_r1_full_3x.png, row 3 right pair.
3. **Lamp direction strips on rows 3/7 are 3 px a side.**
   - At 1x they read as a white and a red tick. The manifest lamp overlay (WP11b) still carries direction.
4. **The base colour under the band differs between 1x and @2x.**
   - The 1x masked pixels are amber; the @2x ones are grey. The mask is present in both (ad27-hdmask.log), so the game's team tint decides the look.
   - How to see: a_hd2x_cells.png and a_hd2x_mask_2x.png.

## Regression look (viewed)
- Idle rows 0-7 (a_idle_3x.png): same as ad26.
- Kneel 0-3 on rows 0/1 (a_kneel_3x.png): unchanged.
- Passenger stage 3 composite with the old a_apc stand-in, all 8 rows (a_pass_s3_3x.png): APC along the deck, chocks and arms as in ad26.
- Contact view (contact_ad27_2x.png), all 8 rows: idle, goods_travel, pallets_3, ramp_b_2 and damaged_heavy. No load crosses a closed gate or ramp.
- @2x viewed on 2 cells: pallets_3 row 1 and ramp_b_2 row 5, beside the 1x and with the @2x mask overlaid. Both carry the far band and the tip band.

## Evidence
- Logs: RUN/evidence/s2/ad27-diff.log (+.out), ad27-size.log (+.out), ad27-motion.log, ad27-hd-check.log, ad27-hdmatch.log (+.out), ad27-mask.log, ad27-hdmask.log, ad27-lamps.log, ad27-heads.log.
- Images (all opened): RUN/tmp/ad27/a_r1_mask_3x.png, a_r1_plain_3x.png, a_r1_full_3x.png, a_r5_3x.png, a_move_heads_5x.png, a_heads_r1_6x.png, a_heads_r5_6x.png, a_lamps_r37_4x.png, a_idle_3x.png, a_kneel_3x.png, a_pass_s3_3x.png, a_hd2x_cells.png, a_hd2x_mask_2x.png, contact_ad27_2x.png.
- Scripts: views.py, full.py, heads.py, heads2.py, hdmask.py, contact.py. They reuse ad26 panels.py and s2-art1f tab.py/lamps.py.

## NOT VERIFIED
- The in-game look: the team tint, the chains WP11b draws, the lamp overlay, and whether the head collar or stripe shimmer reads as flicker at game zoom.
- Not viewed this run: crab/spin, towers_* and arms_0-2 on their own, damaged_light(_goods), and idle12 frames. They are covered by the mask table only. Their mask counts equal the idle values (unchanged geometry).
- @2x: viewed only 2 cells. The rest is covered by numbers (HD12_CHECK, HDMATCH, HDMASK).
