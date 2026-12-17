REJECT: F1 (two vehicles drawn through each other in the portal mouth) is blocking. Playtest stays OWNER PENDING. Review stopped at the guard nudge (call 51); see "Not reached". Bugs: B-069 (F1), B-070 (F2), B-071 (F3).

Reviewer: revc4 (built none of slice 1). Tree: G13_Dev/verify/game @ ca33433b (clean). Drivers in RUN/tmp/revc4/:
play4.gd + run_play.sh (copy of revc2 play2.gd, new flow `_rv4`: real keys and clicks, nothing set by hand), film4.gd + film.sh
(SCRIPTED setup: link opened by hand, vehicles parked with park_practice_vehicle, west wings swapped as tests/test_trips13.gd _make_west;
world stepped by hand with --sim-thread=off, 1 tick per frame while anything moves), sheet.py (2x/3x/4x contact sheets), diffs.py.
Logs: tmp/revc4/play/play-rv4.log, f_*.out. Pictures: tmp/revc4/play/rv4-*.png (42 shots), f_*/ frames, sheets tmp/revc4/z-*.png.

## Findings
1. BLOCKING (look; A25 gap). Two IFVs, one leaving Bunker 1 by the B3 portal while the other arrives through it (film4 mode two,
   NOCAVE, lead 55). The sim takes #75 into the link at t265 and puts #76 at the same eye (9.5,-5.2) at t268; #76 stands there until t282.
   Drawn, the entering and the emerging IFV overlap inside the ring mouth for about 4 frames (114-117 at 1 tick per frame): two hulls
   through each other. Expected: the A25 spacing also covers the mouth (an arrival waits in the link until the departure is gone, or the
   departure waits). Evidence: tmp/revc4/z-twom-mouth.png (3x), z-two-cross2.png (2x), f_twom.out lines "TRIP t265", "M t265", "M t268".
   In play this needs only the practice IFV and Atlas sent opposite ways at about the same time.
2. MINOR (look). An IFV turned back by the cave-in drives to its bay on B3 and snaps its facing about 90 degrees in one tick
   (frame 212 side-on, 213 nose to camera), then passes the parked IFV with bodies overlapping by up to 0.12 tile (radii sum,
   t514-t521). Expected: a turn over several ticks (B-026 family) and clearance. Evidence: tmp/revc4/z-two-cave-turn.png (4x),
   z-two-cave-overlap.png, f_two_cave.out "OVERLAP" lines. (Film mode two with the practice cave-in still armed.)
3. MINOR (refusal without a reason). Network page during the Atlas trip: the link button "Line Link / L1-2: Open" is greyed and its
   tooltip gives no "Unavailable:" reason ("The Atlas on this floor lines the link ... hp 1000/1000"). Evidence: play-rv4.log
   "CARD s4-network-trip", shot rv4-25-s4-network-trip.png.
4. COSMETIC (words). Sending two vehicles says "Sent 2 to Bunker 1: IFV #48, Atlas #86." Internal ids shown to the player.
   Evidence: play-rv4.log t5693.
5. COSMETIC (known taste, again). "Our units are under attack!" (t335) and "Friendly fire!" (t415) during the practice.

## Rechecks that PASS (by play log, real input)
- Step 1: B opens Bunker 1; switcher "1"/"2" with hover tooltips; Network page lists both bunkers; its 3 buttons all act (CLICKALL net0).
- Refusal before any link: U on the IFV gives "There is no open link to Bunker 2." on the alert and the greyed Send tooltip.
- Step 2 / B-016: C on the selected Leviathan starts the bore; no "Paused" alert or label in the log from t202 to the open at t1508.
  Network row "Boring 1/30" says "nothing to do until it opens" (B-013 ok). Link opens by itself with an alert.
- Step 3-4: Atlas trained (t2225), U sends it; Network page shows the one trip; arrives "Bunker 2 · B1: MB-12 Atlas arrived." (t2880).
  Cancel in the link is refused with "That trip is in the link: it cannot be stopped now."
- Step 5 / B-018: one cave-in alert only: "Link Bunker 1 - Bunker 2 blocked by a cave-in at tile 18. 1 vehicle stopped. Next: Reopen
  Link (J)." IFV turns back, parks on B1; Reopen Link (70 ore, "about 20 s") reopens at t4031; IFV arrives at Bunker 2 (t4458).
- Step 6 / B-024: Line Link from Bunker 2 lines it ("is lined: it cannot collapse.", t5448); no false pause alert in the log.
- B-025 / point 4: IFV + Atlas shift-selected on Bunker 2 B1, U: "Sent 2 to Bunker 1"; the Atlas waits with
  "Waiting: another vehicle is driving across the hall." (alert and Network card), then both arrive (t6078, t6368): nothing waits forever.
- B-017 (quick save/load only): F5/F9 mid-boring, mid-trip and mid-wait: link, trips and parked vehicles match after the load, switcher
  still reads ["1","2"], trips finish. Exact tick/hash equality NOT shown: the loaded game resumes unpaused and ran ~15 ticks before my read.
- West portal (A26, test-fixture wings): IFV drives in nose first, darkens into the tunnel, solid, no pop, nothing over ring or wall
  (z-west-ring.png, frames 68-83 at 2x).
- Leviathan bore (film4 bore): drives to the eye (9.5,-5.2) by t140, stays there through 30/30, link opens at t1340.

## Not reached (for a successor)
- Frames of the Leviathan arriving and leaving at 2x (f_bore/ frames exist from the first run, not read; second run with MLOG was queued).
- Atlas lining film: made (tmp/revc4/f_line/, 148 frames, lined at the end), NOT read.
- West emerge: my first film fast-forwarded the arrival's hold at the eye (driver fault), so frames 150-153 jump; rerun with the
  fixed driver (film4 now steps finely in every non-link phase) and read.
- Exact save/load equality: film4 SAVECHK runs (bore, in-link, wait, line) were queued; results in f_*_sc*.out if they finished.
- Menu Save/Load (B-017 proper): my driver did not find the pause-menu buttons ("NO MENU BUTTON Save game"); driver fault, NOT VERIFIED.
- Dig page Link Portal card, borers page reasons, every Network button in the blocked/lined states clicked, surface shots read,
  play screenshots read one by one (sheets tmp/revc4/z-play-00..06.png made, NOT opened), Atlas drum-end-first vs G12 (taste point 6).
