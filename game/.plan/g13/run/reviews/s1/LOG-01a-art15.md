Verdict: ACCEPT B-118 (9bda4cec, view only). Items 1-4 PASS. No new bug. One owner taste note (Atlas leaves a side bay one row off at 1x, under the bar). Partial NOT VERIFIED: the frames while a vehicle stands in the ring were not cropped.

# LOG-01a B-118 trip vehicles turn with their floor path: art director review (ad22)

Reviewer: ad22. I built none of this. Tree `G13_Dev/wt/game`, HEAD 9bda4cec, `git status --short presentation sim` empty at the start. Date 2026-12-17.
Bar: no drive with the drawn hull more than 45 deg off travel for more than about 0.3 tile, at 1x, 2x and 3x; MOTION12_CONTRACT s2 (wheels and tracks roll, no slip); approved art. Nothing here is owner approval.
Tools (all in `RUN/tmp/ad22/`, own APPDATA `tmp/ad22/appdata`): copies of dbg5 `run5.sh`/`trip5.gd`/`sheet5.py` and ad20 `run.sh`/`film.gd`/`faces.py`/`film_l.sh`. Changes to my `trip5.gd`:
- The trip lookup waits until the trip has been seen once. dbg5's early break was real: the trip appears one tick after the send (`PH ifv t110 phase=to_portal` after `send ... t109`). That is why after1 dep-ifv was missing.
- `SPOT` lines and crops for turns on the spot. Stationary frames had no IV line before.
- `CUT=link`: a SCRIPTED cave-in through the real `Links13.cut(w, link, "cave_in")` once the trip is `in_link`. The view stays on A's B3 and films the way back (`back-*` segments). The link is reopened by hand before the next vehicle.
- Emergence strips (`em-*.png`): the last 24 whole frames before the vehicle is back on the floor, cropped round its first floor point.

## 1. PASS. dbg5's missing films rerun (FACE lines; tiles with the drawn face >45 deg off travel)

| run | dep-ifv | arr-ifv | dep-atlas | arr-atlas |
|---|---|---|---|---|
| after1b (1x) | 0.00 (worst 15) | 0.00 (21) | 0.12 (worst 68) | 0.00 (44) |
| after2b (2x) | 0.00 (15) | 0.00 (21) | 0.00 (29) | 0.00 (44) |
| cut3 (3x, mine) | 0.00 (13) | back 0.00 (16) | - | - |
| cut1 (1x, mine) | 0.00 (15) | back 0.00 (21) | 0.00 (25) | back 0.00 (44) |

- dbg5's after3 (3x) for comparison: all four 0.00.
- after1b dep-atlas 0.12 is one update at t373, the first moving tick: drawn -0.39 (r0) against travel -1.57. At t374 it is r7, -1.17, 23 deg off. One update, under the 0.3 bar. It matches dbg5's after1 (0.12, worst 70).
- Frames read at 2x:
  - `tmp/ad22/s1b-ifv.png` (after1b dep-ifv, t111-154, 36 crops). r6 nose first out of bay 1 from the first frame. r7 on the jog (t125-132). r6 into the eye (t141-154). No sideways frame and no pop.
  - `tmp/ad22/s1b-atl-0.png` (after1b dep-atlas, t373-385). t373 shows the parked r0 pose for one frame (0.12 tile). Then r7 with the cab leading.
  - `tmp/ad22/s2b-arr-ifv.png` (after2b arr-ifv, t328-349). r2, nose out from the first floor frame. The cab leads down the hall, no slip.
- Owner taste note, not a bug: the 1x Atlas leaving the side bay (12.5, 2.6) or bay 1 holds r7 for about 1 tile while its travel is due north (r6).
  - The drawn value is 23-29 deg off, so it is under the bar.
  - On screen r7 against north travel is about 27 deg of screen angle. It reads as the B-102 chord leaning into the coming jog, not as a crab.
  - The same rule applies to every vehicle (dbg4, accepted by ad20).

## 2. PASS. dbg5's before and after sheets, read myself (split in halves, read at 2x: `tmp/ad22/dbg5-*-h0/h1.png`)

- Before (`dbg5-before3-dep-ifv.png`, `...dep-a_mb_atlas.png`): both vehicles leave bay 1 tail first.
  - IFV r1 then r0, 122 to 64 deg off, t136-145.
  - Atlas r1 then r0, with the cutter disc trailing, 122 to 83 deg off, t457-463.
- After (`dbg5-after3-dep-ifv.png`): IFV r6 nose first from t136, r7 on the jog, r6 into the hall.
- After (`dbg5-after3-dep-a_mb_atlas.png`): Atlas r7 with the cab leading from t457 (23-29 deg), r6 from t487. Not tail first.
- Drive into the ring. My sheet of the later crops, `tmp/ad22/d5a3-atl-16.png` (t500-536), read at about 1x: the Atlas holds r6 for every frame into the mouth, nose in, with no pop, whirl or snap. IFV (`s1b-ifv.png` t141-154) likewise.
- Staging turn on the spot (my SPOT lines, cut1):
  - IFV at (9.5, -2.0): -1.21, -1.32, -1.44, -1.55, -1.57 over t130-134, about 0.11 rad a tick (the trip's turn_rate). It ends on the sim facing, so the ring opens.
  - Atlas at (9.5, 0.8): -2.27 to -1.81 over t470-474 at 0.11-0.12 rad a tick.
  - Smooth, no snap.
- Out of the ring, nose out:
  - `tmp/ad22/em-atl-pair.png` (cut1 back-atlas). The empty mouth (em20-23, link blocked), then t764-767 r2 with the cab and cutter leading out of the mouth, down-left. No row change across those frames.
  - The IFV is r2 and nose out from its first floor frame in every arr/back run.

## 3. PASS. Turn-back after a cave-in mid-trip (filmed, not only the unit test)

- `CUT=link bash run5.sh wt cut3 3` (IFV) and `cut1 1` (IFV and Atlas).
- cut1 IFV: cut at t152 (`Stopped: the link is blocked ahead (cave-in). Waiting.`). `Turned back: the link is blocked.` at t352. Out of A's eye at t353 (ring=true). to_bay drive to (8.5, 2.6).
- The vehicle reverses inside the link, unseen, and comes out of the eye nose first.
- The drive back to its bay turns with its path. back-ifv 0.00 tile (worst 21 at 1x, 16 at 3x) and back-atlas 0.00 (worst 44, the path corner). Per tick, cut3 back-ifv:
  - r2 at 0 deg off for t402-427;
  - 6 and 16 deg into the corner (t429-431);
  - r3 at 5, 7, 1 and 0 deg (t433-439).

## 4. PASS. No regression on ordinary move orders (ad20 drivers on wt)

- B-110/B-102 legs. `bash run.sh wt ifv ifv_w; python faces.py ifv_w.out` gives:
  - L1-L3 >45 deg 0.00 tile;
  - L4 (180-deg start and reversing redirect) >45 deg 0.22 tile, >30 deg 0.86, rows r5:1 r1:4 r0:12 r4:8 r5:4 r6:11 r7:81.
  - Identical to ad20's c11f6cab numbers (0.22 / 0.86).
- Mirrored corners. `MIR=1 bash run.sh wt corner cor2_w`, compared with `../ad20/cor2_v.out`:
  - 90 deg 0.00 tile (worst 41);
  - 135 deg 0.22 tile (worst 68);
  - 160 deg 0.33 tile (worst 105);
  - same row sequences, all three ticks later than ad20's run (start timing only).
- Boring film. `TREE=wt MODE=job MAXF=24 film_l.sh a_mb_leviathan ad22boring` gives `24 row=6`.

ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/evidence/s1/ad22-after1b-dep-ifv.png, ad22-after1b-dep-atlas.png, ad22-after2b-arr-ifv.png, ad22-cut1-atlas-back.png, ad22-d5a3-atlas-ring.png (trip vehicles turning with their floor path, 9bda4cec)

## NOT VERIFIED
- Frames while a vehicle stands in the ring were not cropped: the trip5 crops fire on movement or face change only, and the emergence strip ends when the unit is back on the floor list.
  - Atlas on the way back: t732-763 at 1x (ring=true at t732, first moving crop t764).
  - The nose-out direction is verified on both sides of that window, not frame by frame inside it.
- `tmp/ad22/s2b-atl.png` (2x Atlas departure, 40 crops) was made, not read; numbers only (0.00, worst 29).
- Leviathan trips: no trip films (the IFV and the Atlas only).
- Sim-thread on: not rerun by me (dbg5's after3t only).
