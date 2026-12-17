# C-play-5: G13 slice 1 play review (revc6, partial: guard nudge at call 38)

**Verdict: ACCEPT for play so far (no blocking finding).** One minor speed finding (F1, B-091; it is B-082's "shows as a hitch in play"
condition). Stopped at the guard nudge; the NOT VERIFIED list is the remaining work. Playtest stays OWNER PENDING.

Reviewer: revc6 (built none of slice 1). Build: G13_Dev/verify/game @ f09a8a6a. All runs windowed, real renderer (logs: "OpenGL API 3.3.0
... AMD Radeon"), `--sim-thread=off` (sim on the main thread: a worst case for frame time). Driver: tmp/revc6/film6.gd via run6.sh
(modes perf, b085, atlas); sheets by tmp/revc6/pick.py.

## Findings
1. MINOR (speed, B-091). Frame hitches when many vehicles first turn on a bunker floor; they track ArtCatalog's main-thread hi-def builds
   (B-082), not the B-080 floor-frame work. Steps: `bash tmp/revc6/run6.sh verify perf perf2 network13,practice13` (B1 portal floor B3,
   SCRIPTED: 10 extra vehicles placed past the 2-bay limit; their drives are real `understrike_order` moves out at frame 200, back at 950,
   4 SCRIPTED arrivals at the lift landing at 1700). Seen (tmp/revc6/perf2/frames.tsv, perf2.out STAT lines):
   - turn1 (first turn, 750 frames): delta worst 100.00 ms, p99 50.00 ms, mean 17.98, 14 frames >33 ms, 7 >50 ms, all in frames 202-301.
   - turn2 / arrive (caches warm): worst 16.67 ms, p99 16.67 ms, no frame >33 ms. Entry: worst 57.2 ms (frame 52, first draw).
   - Nearly every slow frame has ArtCatalog._hdf growing that frame (column hdf, dHDF 1-3: 202, 209, 210, 235, 243, 244, 297...): a hi-def
     frame built on the main thread on first draw. The view's floor-frame work (ff_usec) is small: p99 2.30 ms, worst 10.57 ms (frame 243).
   - Run 1 (perf1, no hdf column): turn1 worst 36.5 ms p99 25.9; turn2 worst 83.3 ms (frame 1076, no stand-in pending, ff 53 us) p99 20.8.
     Runs vary (shared machine). Expected: no visible hitch while vehicles turn. Performance.TIME_PROCESS updates about once a second here
     (41 distinct values), so it is not a per-frame measure; frame delta is used.

## Rechecks that PASS
- B-080 floor-frame work off the main thread: ff_usec p99 0.1-2.5 ms in every phase of perf1/perf2 (budget FF_BUDGET_USEC 2000; one 10.6 ms
  frame). Stand-in frames: 193 (perf1), up to 18 pictures pending at once (perf3 SHOT p-0213).
- Pop/ghost (B-080 stand-in): perf3 (SHOTS=1) whole frames while stand-ins are drawn; z-pop.png (frames 210-213 with 10-13 pending, 228, 233
  settled, 2x): same art, same size, no ghost, no double outline, no wrong row seen. (Vehicles overlap each other and the module-slot frame
  there: my SCRIPTED crowding past the bay limit, not a game bug.)
- Lighting (B-083/B-086): portal floor B3 full frame (b085n/whole-waiting.png) and hall crops (z-pop.png, z-b085n.png): units solid, not washed
  out, on and off the light pools; props near the lamps look normal. No see-through hull seen.
- B-085 north (b085n, b085n2) and west (b085w): arrival emerges at A's eye t271-284 (west t310-323); the IFV put at the eye that tick and sent
  waits with "Waiting: a vehicle is coming out of the portal." (12 ticks while the emerge lasts), enters the mouth at t298 (west t337) after the
  mouth is clear, bad=[] (never in during the emerge), both trips end, it arrives at B/B1. z-b085n.png: it stays at the eye until the other has
  driven off, then turns in. The hulls overlap at the eye during the emerge because the driver teleports it there (as test_trips13 _b085_run
  does): driver, not game.

## NOT VERIFIED
- Reason on screen for B-085: b085n2/whole-waiting8.png (8 ticks into the wait) saved, not read. The first whole shot (same tick) shows no alert yet.
- Atlas drum-end first vs G12: films made with the same driver and real `understrike_order` moves on B1: tmp/revc6/atl12 (base 979f0fbd) and
  tmp/revc6/atl13 (verify), 225 crops each; the sim path and facings are identical (AT lines: same ufp/face per frame, e.g. face -0.56 east-
  bound end, 3.14 west). Frames not compared by eye.
- West emerge at 2x: b085w/eye-*.png (west film on this build) not read.
- Link Portal card placement: traced in code only: on B3 of Bunker 1 the card is disabled ("This floor already has a portal.", hud.gd:1769),
  which explains revc5's NO CHANGE (it clicked on B3). Arming sets floor_view.plan_mode {kind wing, template portal} (button tinted gold).
  Not clicked on B1/B2 on screen.
- Step screenshots one by one at full size; five bat steps re-run on f09a8a6a (PLAY_G13_S1.bat / run_play.sh): not done.
- Perf with the sim thread on (the bat default): not measured.
