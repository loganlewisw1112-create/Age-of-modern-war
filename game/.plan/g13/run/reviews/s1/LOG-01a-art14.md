Verdict: ACCEPT for B-110, B-111, B-109, mid-path corners and B-108 (items 1-3, 6). Partial review: guard nudge at call 43, so the B-096 boring frames were checked by numbers and a 0.5x contact sheet only, and the trip alert-line film was started but not read (see NOT VERIFIED). No new must-fix bug.

# LOG-01a portal, fix round dbg4 (B-110/B-111/B-109) and B-108: art director review (ad20)

Reviewer: ad20. I drew none of this art. Build c11f6cab (`G13_Dev/verify/game`, detached), compared with `G13_Dev/base/game` (G12). Date 2026-12-17.
Bar: MOTION12_CONTRACT section 2 (wheels roll, no slip), B-110 requirement (no drive of more than a fraction of a tile more than 45 deg off the hull), approved art. Nothing here is owner approval.
Tools: `RUN/tmp/ad20/` (ad19's run.sh/film.gd/faces.py/sheet.py copied; film.gd adds mode `corner`: sim-path corners of 90/135/160 deg without a stop, env MIR=1 mirrors them into open floor, then leave the bunker, a real 1.7-tile move unseen, return). Base films for legs 1-4: ad19's `tmp/ad19/ifv_b.out`, `lev_b.out` (base is frozen, same driver). Note: the IV log lags the view one tick, so each instant flip counts about one tick (0.22 tile IFV) in faces.py; base logs sim facing (drawn=-9) and has no lag.

## Findings

1. **PASS. B-110 IFV start and reversing redirect now read as G12's snap.** `faces.py ifv_v.out` (c11f6cab): L4 >45 deg 0.22 tile, >30 deg 0.86; G12 (`../ad19/ifv_b.out`) 0.21 / 0.42; e8fe5b78 was 4.75. Same numbers as dbg4's final film. Legs 1-3: 0.00 tile >30 deg.
   - `sD_l4a.png` (V/B568-585, read ~2x): parked r5 (V568-570), flips to r1 in one update at V571 (G12 at B570, one tick earlier), r0 from V575 (G12 B576). No sideways or backwards drive in any frame.
   - `sE_l4b.png` (V/B586-603, read ~2x): redirect flips r0 to r4 in one update at V587 (G12 B586). Drives west in r4. At the 90-deg corner north the hull starts turning 3 ticks before the corner (n592-594, drawn -177/-169/-159 while travel is 180) and goes through r5 for 4 ticks (-148..-113) into r6; G12 snaps r4 to r6. Worst off-travel while driving north: 45 deg for one tick (n596). This is smoother than G12.
   - Not worse than G12 in any way the owner would see: the far turn is G12's one-update snap, one tick later.
2. **PASS with an owner taste note. Leviathan 180-deg start.** `faces.py lev_v.out x 3.6`: L4 >45 deg 0.22 tile (G12 0.07, e8fe5b78 0.72), rows r4:1 r6:1 r7:1 r0:63. `sL_l4start.png` (V/B2126-2137, read at 2x): V2130 r4, V2131 r6 (rear quarter), V2132 r7 (approved flat side view, one tick), V2133 r0. A three-frame whirl in 0.15 s over 0.2 tile; G12 flips r5 to r1 in one frame (B2130). Neither is a realistic 30 m machine turn; the whirl is not a slide and shows only approved rows. Taste, not a must-fix: OWNER CALL row added (updates the 0.55 s figure in row 21). The sim-level pivot stays the existing OWNER CALL.
3. **PASS. Mid-path corners without a stop** (`cor_v.out`/`cor_b.out`, `cor2_v.out`/`cor2_b.out` mirrored; IFV).
   - 90 deg (C1): turn starts 3 ticks (0.65 tile) before the corner (n015-017 drawn 6/15/22 deg while travel 0), r1 for 4 ticks, r2 4 ticks after; worst 41 deg, 0.00 tile >45. G12 snaps r0 to r2 (0.15 tile >45, worst 47).
   - 135 deg (C2): starts 3 ticks before, r3 (or r1 mirrored) 2 ticks, r4/r0 4 ticks, then the travel row; 0.22 tile >45 (log-lag tick), worst 68 for one tick. `sCorners.png` row 1 and `sMirror.png` row 1 (read ~2x): a progressive turn, no crab. G12 snaps three rows in one frame.
   - 160 deg (C3): r6, r5 one tick each, r4 4 ticks, r3; 0.33 tile >45 deg, worst 105 deg for 0.11 tile at the corner tick (incl. the one-tick log lag). `sMirror.png` row 2 (V376-383 read ~2x; the first C3 run was hidden behind the gate wall in `sCorners.png` row 2): the hull sweeps round in 3 frames while advancing about 0.4 tile; no sideways drive after that. G12 snaps r7 to r3 in one frame. Acceptable for a hairpin; slightly over dbg4's own test SLIDE_MAX 0.3 by faces.py's count, which includes the lag tick.
4. **PASS. B-111 no row pop after a stop.** IFV L3 end (`faces.py ifv_v.out x`): drawn -158.1 r4 at t430, enters r5 at -157.4 on its last moving tick t431 (d0.115), then r5 unchanged t432-436. Leviathan L3 end stays r4 (-160.9 at the last moving tick t1537, -157.6 still at t2156): no pop.
5. **PASS. B-109 return shows the sim facing at once.** `cor_v.out`: before leaving the hull was r1 (sim 0.436); moved unseen 1.7 tiles to sim -2.356 (< FACE_JUMP 3.0). First bunker frame back n571 drawn = sim -2.356 (r5); n570 is still the surface frame. `sCorners.png` row 3: V571-577 r5 standing, identical to G12 B571-577. No turn on the spot.
6. **PASS. B-108 warm-up changes no pixel.** `tmp/ad20/ifv_v/whole-0.png` (c11f6cab) against `tmp/ad19/ifv_v/whole-0.png` (e8fe5b78): PIL difference bbox None.
7. **Boring film (B-096/B-079), numbers only.** `MODE=job MAXF=24 bash tmp/ad20/film_l.sh a_mb_leviathan ad20boring` (copy of fx36/film_l.sh pointed at verify with TREE, output in tmp/ad20 so fx36 is not wiped): `grep -o row=[0-9] tmp/ad20/ad20boring.out | sort | uniq -c` gives `24 row=6`. Contact sheet `tmp/ad20/bor_all.png` read at about 0.5x: no frame shows the flat side view at that size. The 1.5x sheets `tmp/ad20/bor15_0..2.png` were made but not read.
8. **Infantry pixel identity: explained, not a regression.** Same art: `git diff --stat 979f0fbd c11f6cab -- assets` adds 98 files, none for the rifleman. Same sprite call in both trees (`ArtCatalog.entity_sprite(proxy, col, _t)`, `_t += delta`, wall clock), so the walk-cycle phase differs run to run. G13 draws floor units through `floor_pictures` (pre-scaled floor frame, `_on_grid` pixel snap, B-080) where G12 drew the texture straight, which explains the thin outline differences. `tmp/ad20/inf4x.png` (13 frames, 4x): same soldier design in both trees, leg pose and visor highlight differ by phase. `infphase.py`: 2/691 crops identical at the same index and no same-position match within 60 frames, as expected from wall-clock phase plus moving positions.

ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/tmp/ad20/sD_l4a.png, sE_l4b.png, sMirror.png, sCorners.png (bunker vehicle facing in motion, c11f6cab)

## NOT VERIFIED
- Boring frames at 2x (`tmp/ad20/bor15_0..2.png` made, not read); only row=6 24/24 and a 0.5x contact sheet.
- Trip waiting at a portal, alert-line words readable: `bash tmp/ad20/run_trip.sh verify b092 trip network13,practice13` was started in the background (output `tmp/ad20/trip/`, `trip.out`, rs-NN whole shots; log `tmp/ad20/chainH.log` prints TRIP-DONE); not read.
- Leviathan mid-path corners (only IFV corners filmed); Leviathan corner turns are known from its legs 1-4 only.
- Infantry per-frame identity at a fixed phase (cause traced by code; no fixed-_t render).

## ad21 addendum

Reviewer: ad21 (drew none of this). Build c11f6cab (`G13_Dev/verify/game`). Finishes ad20's "left" list. Nothing here is owner approval.

- **T1 PASS. Boring frames 0-23 (B-079/B-096).** Read `tmp/ad20/bor15_0.png`, `bor15_1.png`, `bor15_2.png` at 1.5x, every frame: all 24 labelled row=6 (face -1.571; f02 -1.422, f03 -1.220, f04 -1.216 during the side step, still row 6). The drum and cutter ring face the portal eye in every frame, including the side step f02-f05 where B-096 popped; no flat side elevation, no box-faced drum, no ring edge-on. f09-f23 the machine sits in the eye while "Boring 0..12/30 tiles" counts up. Note only: the film label crops the top alert text ("the Leviathan is mo...") in f00-f07; harness crop, not game.
- **T2 PASS. Trip film b092** (`tmp/ad20/chainH.log` = TRIP-DONE; `trip.out` EXIT 0). Whole shots `trip/rs-00-t165`, `rs-01-t176`, `rs-02-t191`, `b092-3-dep-in`, read at 2x in `tmp/ad21/trip_sheet.png`. rs-01: "Bunker 1 · IFV: Waiting: a vehicle is driving clear of the portal eye." crisp, top left, no overlap (portal room is north/top right here; B-097 west overlap not exercised). True: the idle IFV at the eye took its net13_clear order at t176 (trip.out) and in rs-02 has driven past the sent IFV; dep reason '' at t191. This film never shows the two hall phrasings, so I filmed them (T3).
- **T3 PASS with a cosmetic bug. Hall words** (new mode `hall` in `tmp/ad21/trip.gd`: two IFVs parked in bays 1/2, both sent A->B by the player send command on t98, second selected). `cd RUN/tmp/ad21 && bash run_trip.sh verify hall hall2 network13,practice13`; `hall2.out` per-tick HT lines; sheet `tmp/ad21/hall_sheet.png` (rs-01..04 at 1.3x).
  - t106/107 "Waiting: another vehicle is driving across the hall." - true: IFV #74 drives out of bay 1 (y 0.87 to -2.0, t106-t121).
  - t122 "Waiting: another vehicle goes first across the hall." - true: #74 stands at its turning point y=-2.0 t121-t129.
  - t142 "...is driving across the hall." - true: #74 drives t130-t143 into the eye (B-104 damping, WORDS_HOLD 3 rechecks, as accepted). #75 starts t147.
  - Readable in all four shots, no label overlap. Text changes 16 and 20 ticks apart, no 5-tick blips.
  - Bug B-114 (cosmetic): the Waiting line is never cleared when the wait ends; it stays the 9-s alert life, so rs-04-t147 shows #75 moving under "Waiting", and b092-3-dep-in (t205) shows the sent IFV in the portal mouth under "Waiting: a vehicle is driving clear...". Not must-fix.
- **T4 PASS (numbers only). Leviathan mid-path corners.** `cd RUN/tmp/ad20 && VDEF=a_mb_leviathan SC=3.6 MIR=1 bash run.sh verify corner lcor_v; python faces.py lcor_v.out x 3.6 | grep ^L`: L1 (90) >45deg 0.00 tile, worst 44, r0>r1>r2; L2 (135) 0.07 tile, worst 70, r2>r1>r0>r7; L3 (160) 0.14 tile, worst 108, r7>r6>r5(1 tick)>r4>r3; L4 return r5 standing 217 ticks. Better than the IFV's own corners (0.22/0.33) and progressive one row at a time. Frames `tmp/ad20/lcor_v/iv-*.png` (2348) not read.

### NOT VERIFIED (after ad21)
- Leviathan corner frames by eye (`tmp/ad20/lcor_v/iv-*.png`): numbers only.
- B-097 west-wing overlap with the hall phrasings (hall film was north wing only).
- Infantry per-frame identity at a fixed phase (unchanged from ad20).
- Whether the boring drum visibly turns while it sits in the eye (stills only).

ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/tmp/ad20/bor15_0.png, bor15_1.png, bor15_2.png; RUN/tmp/ad21/hall_sheet.png; RUN/tmp/ad21/trip_sheet.png
