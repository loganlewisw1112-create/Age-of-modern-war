# Crew figures (crew12): men no longer drawn through each other, frame swap, hi-def reduced-crew sheets

Units: MG crew (`a_g71_mg_crew`), HMG team (`a_hmg_team`), AT rocket team (`b_at_rocket_team`),
commander (`b_commander`), grenadiers (`b_grenadiers`). Code: `tools/art/g12_rb_crew.gd` (the only file changed).
Nothing under `assets/` was written; every build went to `.plan/s12/tmp/crew12/`.

## 1. No man drawn through another

### What changed
The placement step (`_declutter`) picks, for each man who may move, one place out of a short list of nearby places.
Before, a place was judged by how much the men's boxes cut each other. Now it is judged by the pixels the men
actually share:

- Every pixel a man shares with a man already placed costs 2000; every shared pixel past 6 in one pair costs
  200000 more. Shared pixels are counted wherever two boxes meet, also a thin overlap (a hand or a muzzle across
  the other man). Pairs marked `touch` (loader at the gunner's breech, aid man on the casualty, carrier and
  casualty) are left out, as the task says.
- The frames of one motion are placed together (crawl cycle, fall, knock-down, drag, carry, aid drill), so a man
  keeps one place through the motion and does not jump between frames.
- A casualty of the MG and HMG crews may lie turned a quarter turn either way. The aid man follows the casualty
  (moves and turns with him), and the casualty is placed with room left for the aid man.
- Off the weapon (lying, falling, carrying), every man but the first may shift up to 12 px across and 8 px up or
  down on screen to stay clear of the others.
- A man stays inside his sheet cell: the first pixel into the 2 px clear ring at the cell edge costs 60000, every
  pixel past that 400000 (that would be cut off in the sheet). Standing inside the unit's equipment (crates,
  sandbags, stakes) costs 500000.
- The placement step draws each man on a whole-pixel origin, the same grid as the sheets, so the pixels it
  measures are the drawn ones.

### Numbers (probe over every frame, row and alive count of the five crews)
| | before | after |
|---|---|---|
| pairs sharing more than 6 px, weapon frames | 23 (MG 9, HMG 14) | 0 |
| pairs sharing more than 6 px, all other frames | 720 (MG 125, HMG 157, AT 131, grenadiers 307) | 0 |
| largest share in a non-touch pair, other frames | 59 px | 6 px or less |
| pairs whose boxes cut each other, weapon frames | 196 | 63 |
| pairs whose boxes cut each other, other frames | 2377 | 925 |
| men kept off the weapon who share more than 2 px with it | 2 | 0 |

"Before" is the rb_crew4 version of the file, measured by the same probe with its old rule (only pairs whose boxes
cut by more than 2 px both ways). The two "more than 6 px" rows after are measured with a stricter rule (any two
boxes that meet, also a thin overlap), so they count at least as many pairs as the old rule would. The box-cut rows
use the old rule in both columns.

Sheet cells where a figure touches the cell edge (cut off), all sheets of the five units: 594 before, 553 after;
no cell is cut that was not cut before (41 fewer).

### How it was checked
- Probe: `.plan/s12/tmp/crew12/probe_all.gd -- --all --strict` draws each man of every scene alone with the
  lane's own draw code and counts the pixels each pair shares. Output `.plan/s12/tmp/crew12/probe_5.log`
  (before: `probe_before.log`).
- Edge: `.plan/s12/tmp/crew12/edge.py` lists every sheet cell with an opaque pixel in its outer 1 px ring;
  `edgecmp.py` lists cells cut in the new build and not in the before build.
- Build to scratch `.plan/s12/tmp/crew12/out3` with the final file: `RB_RUN ids=5 ok=5 fail=0`.
  `rb_check.sh <out3> figure`: `ANIM12_CHECK_INF group=g12_fit units=5 ok=5 skip=0 fail=0` and
  `HD12_CHECK group=g12_fit units=5 ok=5 skip=0 upscaled=0 fail=0`.
- Looked at the out3 sheets at 1x and hi-def side by side (fire, prone, fall, drag, aid, cower; commander: idle,
  fire, command, fall, knock-down, cower; all 8 rows): AT team, commander, HMG team with 2 men left, and again the
  HMG team, MG crew and grenadiers. The men read as separate figures and none is cut at the cell edge.
  Pictures: `.plan/s12/tmp/crew12/look3/`.

## 2. Frame swap at runtime
`batch_art._a61_block` swaps sheet columns (idle, walk, fire) at runtime. For the five rebuilt units the idle and
walk columns it swaps in are pixel-identical to the ones they replace (1x and hi-def), and the commander's fire
columns are too. For the four crews it shows the `fire` column in place of the crew's own `fire_s` (they differ by
232 to 1426 px), so the swap must be skipped for sheets drawn from a model. Posted to view12 as need
`a61_swap_rebuilt`: skip the swap when the spec has `rebuilt12`. Not applied yet.

## 3. Hi-def sheets for reduced crews
The pipeline draws hi-def (`@2x`) sheets only for the full crew; a crew with men down is shown from its 1x sheet. A scratch copy of the pipeline (`.plan/s12/tmp/crew12/g12_rb_hd.gd`) draws every alive-count sheet at
hi-def too and records it in the manifest. Check of every reduced-crew hi-def sheet in out3 (twice the size,
same outline as the 1x sheet, real detail rather than an enlarged copy): `ALIVE_HD_CHECK sheets=9 ok=9 fail=0`.
Posted needs: `alive_hd_pipeline` to rbfix12 (`tools/art/g12_rb.gd` `_figure`: draw every alive-count sheet at
hk 2 and record it) and `alive_hd_runtime` to view12 (`batch_art.cache_unit`: a reduced crew uses its own hi-def
sheet when the manifest has one). Not applied yet.

## Not done
- The three pipeline and runtime changes above wait on their owners; until then the game keeps the old swap and
  the 1x sheet for a reduced crew.
- The live sheets under `assets/` were not regenerated (not this lane's job); the new placement shows only after
  the crew group is rebuilt.
- Cells that already touched the cell edge before this work are left as they were (MG idle r7 equipment,
  HMG r3 mast, commander r1 and r2 flag pole, and others in `.plan/s12/tmp/crew12/edge_before.txt`).
- Men against the unit's equipment (ammo cans, crates, sandbags, the commander's flag pole) is checked only by
  where a man stands, not by drawn pixels. In a few lying and falling frames a man is drawn across an ammo can
  (MG crew rows r3 and r7, rows counted from r0), and the commander's flag pole is drawn across him in rows r5
  and r6. Fixed in the close-out polish below.
- Not seen in the running game.

## Close-out polish

The fourth item of "Not done" above is done (lanes polish12b to polish12e): men drawn through the unit's
equipment in lying and falling frames, and the commander's standard drawn across him. Only
`tools/art/g12_rb_crew.gd` changed.

### What changed
- **Men against equipment.** The placement step now also prices a man's body inside the unit's equipment. His
  legs, body, arms and head are checked as points in 3D: 3 or more points inside a crate, can, sandbag or rod cost
  300000, plus 20000 per point. A tall thin item (flag pole, stake, mast, leaning rocket) drawn in front of a man
  and sharing more than 2 px with him costs 250000. This covers the unit's fixed equipment, things on the ground
  and the gear of men already placed.
- **HMG gunner.** In the lying and crawling frames (prone, crawl, drop) the gunner may slide a little, so he lies
  off the emplacement crate.
- **Turned places.** A man who falls or is knocked down (not the first man) may also lie a quarter turn either way
  or half a turn round; a man going prone may lie an eighth turn either way. The turned places are tried after his
  own, so he keeps his own place when it is clear.
- **Last man lying down.** In the prone frames the last man placed may also lie turned 22.5 or 67.5 degrees, and
  each of his places may move 1 px up, down, left or right on screen. Without this the 2 px grid left him 1 px
  inside the cell's clear ring in some rows, and the sheet outline then touched the cell edge.
- **Weights kept.** Each shared pixel past 6 in a pair 200000, the first pixel into the clear ring 60000, each
  pixel past it 400000, as before the close-out.
- **Commander's standard.** Back at its old place (0.9 m behind him and 0.9 m to his right), 2.5 m tall instead of
  3.0, flag to the right. In rows r5 to r7, where that place is nearer the camera than he is, it is planted on the
  same line of sight behind his back instead: 1.3 m behind him in r5 (he falls towards it there), 0.7 m in r6 and
  r7. On screen it keeps its place sideways, and he is drawn in front of it.

### Numbers
Probes over every frame, row and alive count of the five crews. "Before" is the file as crew12 left it
(`.plan/s12/tmp/polish12/g12_rb_crew.before.gd`), measured with the same probes.

| | before | after |
|---|---|---|
| man's body through equipment (in 3D, and more than 2 drawn px shared) | 522 (MG 200, HMG 269, AT 3, grenadiers 50) | 153 (MG 135, HMG 18) |
| of these: MG rows r3 and r7, lying or falling, 3 or more body points | 13 | 0 |
| tall thin item drawn in front of a man | 928 (commander 75, HMG 262, AT 105, grenadiers 486) | 598 (commander 0, HMG 183, AT 59, grenadiers 356) |
| pairs of men sharing more than 6 px, all frames | 0 | 0 |
| pairs whose boxes cut each other, weapon frames | 63 | 133 |
| sheet cells touching the cell edge (cut off) | 553 | 553, none new |

- The MG count left (135) is all the gunner at his gun: his hand beside the feed can or the crate (2 body points,
  128) and the peek frame with one man left (3 points, 7, every row except r3, there before).
- The box-cut count went up (MG 36 to 43, HMG 12 to 28, AT 6 to 24, grenadiers 9 to 38): men moved off the
  equipment stand closer to each other. No pair shares more than 6 px.
- Commander against the old picture (the sheet check's idle rule): 0.69 to 0.88 of its width and 0.85 to 1.23 of
  its height, centre within 1 px, bottom within 3 px, in every row (limits 0.6 to 1.5, 7.8 px, 7 px).

### How it was checked
- Equipment probe `.plan/s12/tmp/polish12e/thru2.gd`: polish12b's `thru.gd` with the unit's equipment built again
  for each row. The original built it once per unit, before the row was set, so it measured the standard at one
  row's place in every row and gave 64 false hits for the commander. Log `.plan/s12/tmp/polish12e/thru_e11.log`
  (`THRU_TOTAL thru=153 up=598`); before: `.plan/s12/tmp/polish12/thru_before.log` (`THRU_TOTAL thru=522 up=928`).
- Overlap probe `.plan/s12/tmp/crew12/probe_all.gd -- --all --strict`: `.plan/s12/tmp/polish12e/probe_e11.log`,
  all five `BIGSUM gunmode_over6=0 other_over6=0 other_max=0`, `PROBE_TOTAL pairs=133 gun_touch=0`; the same probe
  on a copy of the before file: `.plan/s12/tmp/polish12e/probe_before_strict.log`, `PROBE_TOTAL pairs=63`.
- Scratch build of the five crews to `.plan/s12/tmp/polish12/crew`: `RB_RUN ids=5 ok=5 fail=0`.
  `rb_check.sh <dir> figure`: `ANIM12_CHECK_INF group=g12_fit units=5 ok=5 skip=0 fail=0` and
  `HD12_CHECK group=g12_fit units=5 ok=5 skip=0 upscaled=0 fail=0`.
- Edge: `edge.py` on the build, `edgecmp.py` against crew12's `edge_3.txt`: `EDGECMP before=553 after=553 new=0
  gone=0`.
- Looked at 1x and hi-def: MG prone, crawl, fall, knock-down and drop (rows r3 and r7 enlarged), HMG prone, crawl
  and drop, commander idle, fire, command, fall and prone in rows r5 to r7. The men lie beside or in front of the
  crates and sandbags, not through them; the standard stands behind the commander in r5 to r7. Pictures in
  `.plan/s12/tmp/polish12e/`: `view_mg.png`, `view_mg_r37.png`, `view_hmg.png`, `view_cmd_r57.png`.

### Tried and rejected
- Raising the pair, ring and edge costs to 1000000 / 700000 / 700000: an MG man fell through a crate in row r3, HMG
  men lay through the crate in row r6.
- Raising only the ring cost to 500000: the same MG crossing, and HMG men sharing 7 to 10 px in row r6.
- Prone men turned a quarter turn, or 200 places turned instead of 48: no change.
- 1 px moves for every lying man, not only the last: an earlier man took a moved place and crowded the last one
  (HMG men sharing 8 px in rows r3 and r4).
- 1 px moves alone for the last man: HMG drop row r5 still 1 px into the ring (1 px to the left he shares 9 px
  with the man beside him in the crawl frame).
- Standard 1.8 m behind him, flag left: off him in every row, but the unit failed the sheet check against the old
  picture (rows r1, r2, r5, r6).
- Other planted places with poles of 2 to 3 m: 8 places pass the drawing rules, all fail the sheet check (row r0
  or r1 too narrow).
- The old place with a shorter pole: still across him in rows r5 to r7.

### Not done
- Tall thin items drawn in front of men (HMG air-sight mast 183, AT team rockets 59, grenadier range stake 356):
  done in "Last crossings (fin12)" below, now 0.
- HMG crossings in row r4 (the third man's fall through the crate, the second man in the peek frame): done in
  "Last crossings (fin12)" below, now 0.
- The live sheets under `assets/` are not rebuilt; the change shows after the crew group is regenerated.
- Not seen in the running game.

## Last crossings (fin12)

The two open items of the close-out list above: the HMG team's crossings in row r4, and tall thin items drawn in
front of men. Lanes fin12 and fin12b. Only `tools/art/g12_rb_crew.gd` changed.

### What changed
- **Tall thin items move in the rows where they crossed a man.** The HMG air-sight mast, the AT team's spare
  rockets and the grenadiers' range stake keep their own place in every other row. In these rows their own place
  is nearer the camera than a man, so they were drawn across him; there they now stand elsewhere (table `UP_MOVE`):
  - HMG mast: r2 0.2 m to the left; r3 behind the men on their right (1.6 m back, 1.2 m right); r4 1.2 m forward,
    at the end of the sandbags.
  - AT rockets: r3 1.4 m along the crate, off its end.
  - Grenadier stake: r1 and r2 2.4 m back, behind the men; r3 2.4 m forward; r4 in place, pennant flown to the left.

  Each move is the shortest one found that keeps the item off every man in every frame of the row, inside the
  cell, clear of the other equipment, with the idle frame still at the old picture's size and place (place search
  `.plan/s12/tmp/fin12/upsearch.gd`).
- **HMG r4, second man in the peek frame.** He stood in the sandbags only because every other place crossed the
  mast. With the mast moved he takes a clear place.
- **HMG r4, third man's fall: the placement step looks one man back.** When a man is left with no clear place (his
  best place still goes through equipment, through another man or into the cell edge), the man placed just before
  him tries his next 12 places in turn, every man after him is placed again each time, and the run with the lowest
  total cost is kept. In the HMG fall the second man had several equally clear places and took the one that left
  the third man only the crate; now he takes another and the third man lies clear. The cost of a place is
  unchanged (moved as it was into `_place_cost`). fin12 timed the HMG placement at 81 s without and 74 s with it.
- **Sheet origin pinned for the HMG team and the grenadiers** (`"off": [1.0, 2.0]` in `UNITS`). Left to the
  pipeline, the offset is the median over the rows of where the idle frame's bottom stands. Moving the mast and
  the stake changed that median and moved the offset 1 px down for these two units, so every man stood 1 px nearer
  the cell's bottom edge than placed. Pinned at the value the pipeline gave before, as other rebuilt units do.

### Numbers
Probes over every frame, row and alive count of the five crews. "Before" is the file as the close-out polish left
it (`.plan/s12/tmp/fin12/g12_rb_crew.before.gd`; logs in `.plan/s12/tmp/polish12e/`).

| | before | after |
|---|---|---|
| man's body through equipment | 153 (MG 135, HMG 18) | 145 (MG 135, HMG 10) |
| of these: HMG row r4 (fall, peek, loader at the ammo can in deploy) | 8 | 0 |
| tall thin item drawn in front of a man | 598 (HMG 183, AT 59, grenadiers 356) | 0 |
| pairs of men sharing more than 6 px, all frames | 0 | 0 |
| pairs whose boxes cut each other, weapon frames | 133 | 99 (HMG 28 to 12, grenadiers 38 to 20) |
| sheet cells touching the cell edge (cut off) | 553 | 388, none new |

- The 165 edge cells gone are all HMG r3: the mast stood at the cell edge there before.
- Only these rows differ from the before build, in every sheet (all crew sizes, 1x and hi-def): HMG r2 to r4, AT r3,
  grenadiers r1 to r4. The MG crew and the commander are pixel-identical.
- Idle frame against the old picture (the sheet check's rule: size 0.6 to 1.5; centre within 15% of the cell width
  and bottom within 15% of the cell height, each at least 6 px), before and after:

| unit, row | size before | size after | centre off, before / after (limit) |
|---|---|---|---|
| HMG r2 | 0.87 x 1.00 | 0.89 x 1.00 | 2.0 / 2.5 px (7.8) |
| HMG r3 | 1.08 x 0.94 | 1.14 x 0.88 | 6.5 / 7.5 px (7.8) |
| HMG r4 | 1.03 x 0.88 | 1.05 x 0.81 | 5.5 / 5.0 px (7.8) |
| AT r3 | 1.06 x 0.92 | 1.27 x 0.92 | 0.0 / 3.5 px (10.2) |
| grenadiers r1 | 0.80 x 0.97 | 0.91 x 0.90 | 2.5 / 5.5 px (9.9) |
| grenadiers r2 | 0.97 x 0.92 | 1.18 x 0.81 | 3.5 / 7.5 px (9.9) |
| grenadiers r3 | 1.08 x 0.92 | 1.38 x 0.92 | 1.5 / 4.0 px (9.9) |
| grenadiers r4 | 0.89 x 0.90 | 0.94 x 0.90 | 0.0 / 1.5 px (9.9) |

  Bottoms within 3 px in these rows (limit 6 px, AT 7 px).

### How it was checked
- Build of the five crews from the final file to `.plan/s12/tmp/fin12b/crew`: `RB_RUN ids=5 ok=5 fail=0`, fit
  offsets HMG (1, 2) and grenadiers (1, 2), as before.
- `rb_check.sh <dir> figure`: `ANIM12_CHECK_INF group=g12_fit units=5 ok=5 skip=0 fail=0` and
  `HD12_CHECK group=g12_fit units=5 ok=5 skip=0 upscaled=0 fail=0`.
- Edge: `edge.py` on the build, `edgecmp.py` against the polish12e build (`edge_e11.txt`) and against the live
  sheets in `assets/art/g12_fit` (read only): both `EDGECMP before=553 after=388 new=0 gone=165`.
- Equipment probe `.plan/s12/tmp/polish12e/thru2.gd`: `THRU_TOTAL thru=145 up=0`
  (`.plan/s12/tmp/fin12b/thru_f3.log`).
- Overlap probe `.plan/s12/tmp/crew12/probe_all.gd -- --all --strict`: all five
  `BIGSUM gunmode_over6=0 other_over6=0 other_max=0`, `PROBE_TOTAL pairs=99 gun_touch=0`
  (`.plan/s12/tmp/fin12b/probe_f3.log`).
- Idle size: `.plan/s12/tmp/polish12c/ratio.gd` on the build (`.plan/s12/tmp/fin12b/ratio_f3.log`).
- Looked at the 1x sheet (enlarged 4 times) beside the hi-def sheet: HMG idle, walk, fire, crouch and knock-down in
  r2 to r4; HMG fall and peek in r4, also beside the before build; AT idle, fire, prone, fall and knock-down in r3;
  grenadiers idle, walk, fire and fall in r1 to r4, r3 also beside the before build. The mast, the rockets and the
  stake stand on their own next to the men and read as before. In the r4 fall the men lie beside the sandbags,
  not through them; in the r4 peek frame no man stands in the sandbags. In grenadier r3 the stake stands about 1 m
  out from the men; its pennant is edge-on there, as it was before. Pictures in `.plan/s12/tmp/fin12b/`:
  `look_hmg_mast.png`, `look_hmg_r4.png`, `look_hmg_r4b.png`, `look_at_r3.png`, `look_gren.png`,
  `look_gren_r3b.png`.

### Tried and rejected
- More places, more turned places or wider places for the third HMG man in the r4 fall: none is clear while the
  second man keeps his first place. Hence the look-one-man-back step.
- The item moves without the pinned offset: the probes give the same numbers, but 1030 new cells touch the cell
  edge (HMG every frame of r0 to r2, grenadiers r6 and r7).

### Not done
- Fixed later by art12z (2026-12-08): the probe now gives `THRU_TOTAL thru=0`, and the crews no longer carry
  sandbags or crate stacks ([art12z.md](art12z.md)). As it was here: men's bodies through equipment, MG 135 (the gunner's hand beside the feed
  can or the crate, and the peek frame with one man left) and HMG 10 (r2: the gunner lying by the emplacement crate
  in the fall, knock-down and unconscious frames, 2 body points and 4 px, every crew size; r6: the third man in the
  full crew's fall, 1 point and 17 px).
- HMG r3: the idle frame's centre is 7.5 px off the old picture's, inside the 7.8 px limit but close.
- The live sheets under `assets/` are not rebuilt; the change shows after the `g12_fit` group is regenerated
  (need `regen.crew` posted to the orchestrator).
- Not seen in the running game.
