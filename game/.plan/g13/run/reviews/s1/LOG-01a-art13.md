Verdict: REJECT (B-102's ordinary 90-degree turns are fixed and B-096 still holds, but any start that needs a turn of more than about 90 degrees, or a redirect that reverses the path, still slides the IFV sideways or backwards for 2.6-3.9 tiles: finding 3 / B-110)

# LOG-01a portal, fix round dbg2/dbg3 (B-102) and fx50 (B-095): art director review (ad19)

Reviewer: ad19. I drew none of this art. Build e8fe5b78 (`G13_Dev/verify/game`, clean, detached), compared with `G13_Dev/base/game` (G12) and with ad18's 7cd30e7b captures. Date 2026-12-17.
Bar: `docs/g12/MOTION12_CONTRACT.md` section 2 (wheels roll without slipping), the brief's B-102 requirement (the hull turns with the path while driving, no sideways crab, no row held for only one frame), and the owner's approved art. Nothing here is owner approval.
Guard nudge at call 53: the review stops here. The trip/alert-line film was not run (see NOT VERIFIED).

Tools (all in `RUN/tmp/ad19/`): `film.gd` + `run.sh` (ad18's driver copied; it films every tick, not every second tick; env VDEF, INF, SC; adds leg 4: a 180-degree start from rest, then a redirect north while driving). `faces.py` gives the per-tick hull angle against the travel direction for each leg; `sheet.py` makes the 2x sheets. Logs: `ifv_v.out`/`ifv_b.out`, `lev_v.out`/`lev_b.out`, `inf_v.out`/`inf_b.out` (v = e8fe5b78, b = base).

## Findings

1. **PASS. B-102 fixed for the turns ad18 filmed.** The IFV legs are the same sim in both trees. `faces.py ifv_v.out`:
   - L1 (jog east): worst 15 deg off the path, 0.00 tile more than 30 deg off. The jog holds row 0; there is no flick, where G12 flicks r1 for 5 ticks.
   - L2 (turn south): 0.00 tile more than 30 deg off, worst 14 deg; r1 to r2 at the first driving tick. At 7cd30e7b this leg was 2.83 tiles more than 45 deg off, worst 80 deg (`faces.py ../ad18/ifv_v.out`).
   - L3 (turn west): 0.00 tile more than 30 deg off; rows r3:4 then r4 while driving. At 7cd30e7b it was 3.01 tiles more than 45 deg off.
   - 2x sheets `sB_l3start.png` (V366-V383 against B): the hull turns with the path within 1-3 ticks of G12. No crab and no pivot after the stop. The shortest row held inside any leg is 4 ticks, so no row is shown for one frame.
   - The turn starts when the vehicle starts to drive. A mid-path corner starts about one reach before the corner (dbg2 design). I saw that only in the numbers for the L3-end diagonal, not on a filmed corner.
   - dbg2's `evidence/s1/dbg2-legs.png` matches my film.
2. **PASS. B-096 still fixed.** I viewed all 24 frames of `evidence/s1/dbg2-boring.png` at 2x: `tmp/ad19/bor2x_0_3.png` and `bor2x_4_7.png` at about 1.8x after the Read downscale, `bor2x_8_13.png`, `bor2x_14_19.png` and `bor2x_20_23.png` at about 1.9x.
   - The Leviathan faces NE, into the eye, with its drum and cutter ring toward the bore, in every frame, including the side step in frames 3-4.
   - No frame shows the flat side elevation, so B-079 holds.
   - Frames 12-23 sit in the ring with the same facing and nothing pops. `dbg2-boring-faces.log` gives row=6 in all 24 frames.
3. **MUST-FIX (major, motion; G13 and G12 floors). A big-angle start or a reversing redirect still makes the IFV drive sideways or backwards. Logged as B-110.** Leg 4 (`sD_l4a.png`, V568-V603, read at 2x; `sE_l4b.png` made but not read):
   - **Start from rest, path 180 deg behind the hull** (t596-t607). The IFV drives east at full speed from the first tick while the hull steps r5, r4, r3, r2, r1, 4 ticks per row (158, 113, 68, 23 deg). The nose points west, then south-west, then side-on (V575-V578 show the screen-horizontal side view sliding screen down-right). That is 2.6 tiles more than 45 deg off the travel.
   - **Redirect while driving** (order at t611; the sim path first goes back west 2.2 tiles to x 6.5, then north). The hull, nose east, drives backwards, then turns through r2, r3, r4 and r5 while the vehicle goes west and then north (t611-t628).
   - Leg total: 4.75 tiles more than 45 deg off, worst 157 deg. G12: 0.21 tile (it snaps the row at once).
   - Cause (design, not traced in code): the row dwell (FACE_ROW_TICKS 4) caps the turn at 45 deg per 0.2 s while the sim drives 0.216 tile per tick from the first tick, so a 180-degree turn covers about 3.4 tiles.
   - This happens in ordinary play: any parked vehicle ordered to a point behind it, and any redirect whose path doubles back.
   - Required: no drive of more than a fraction of a tile at more than 45 deg to the hull, in any start or redirect.
   - **Leviathan** (`lev_v.out`, SC 3.6, `sL_l4start.png` read at 2x): the same 180-degree start spins the borer r5, r6, r7, r0 in 11 ticks (0.55 s) over 0.72 tile. Row 7, the approved flat side elevation, shows for 4 ticks mid-spin. It drives less far off (0.72 tile more than 45 deg), but a 30 m borer turning half a circle in half a second is not MOTION12-realistic either.
4. **MINOR (art, motion). A stopped vehicle pops one row about 0.25 s after it stops. Logged as B-111.**
   - `sC_l3end.png`: V402-V407 show the IFV stopped in row 4. At V408 (t433) it flips to row 5 on the spot, while the drawn angle moves only from -157.6 to -157.4 deg.
   - Cause: the path ends at -157.4 deg, 0.1 deg inside row 5. The driving hysteresis (FACE_ROW_MARGIN) keeps row 4 to the stop, and then the stop goal (the sim facing) crosses the boundary.
   - The Leviathan does the same (`lev_v.out` t1537-t1538: -160.4 to -157.4, r4 to r5, 5 ticks after the stop).
   - G12 changes this row while still driving, which reads naturally.
   - The ordinary stop-turn (L1 end: stop, then a 32-deg turn on the spot) is unchanged from 7cd30e7b and is still the owner's call (ad18 finding 4).
5. **PASS, but only for the hull angle and position. Infantry move the same in both trees** (INF=1 VDEF=rifleman, 4 legs).
   - The sim positions and facings are identical: `diff` of the IV lines up to `drawn=` gives 0 lines. `faces.py` gives the same numbers for both trees, worst 19 deg.
   - Infantry facing is drawn straight from `ufacing` (`_unit_slots`); they are not in `_faces`.
   - The pixels differ (`inf_cmp.png`, 691/691 crops), and the difference includes thin outlines on the soldier. I could not prove that this comes from animation phase or from G13 art (98 asset files added since G12) rather than from a change. NOT VERIFIED at the pixel level.
6. **PASS. Hi-def and floor art unchanged by fx50's warm-up.** `ifv_v/whole-0.png` (e8fe5b78, whole 1600x900 window at the same frame) is pixel-identical to ad18's `tmp/ad18/ifv_v/whole-0.png` (7cd30e7b): PIL difference bbox None, 0 px. Base is identical across the two runs too. Floor, props, tiles, HUD and the IFV hi-def sprite therefore render byte-for-byte as at 7cd30e7b. I did not re-run ad18's md5 dump (`hd_dump.gd`).

ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/evidence/s1/dbg2-boring.png
Not passed: the bunker vehicle facing rule in motion (finding 3 / B-110, finding 4 / B-111).

## NOT VERIFIED
- Trip waiting at a portal with the alert-line words (B-098/B-100: "driving across the hall", "goes first across the hall", MOUTH_WAIT_MOVE) readable on screen: driver ready (`tmp/ad19/trip.gd` + `run_trip.sh`, a whole-window shot at every reason change). Not run before the guard nudge.
- A filmed mid-path corner without a stop. Only the start, stop and redirect cases were filmed.
- Infantry pixel identity (finding 5).
- ArtCatalog md5 dump on e8fe5b78 (finding 6 rests on the whole-window pixel compare).
- `sE_l4b.png` (V604-V633) was made but not read; the numbers come from the log.
