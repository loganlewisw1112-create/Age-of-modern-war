# C-play-6: G13 slice 1 play review (revc7)

**Verdict: ACCEPT for play (no blocking finding).** B-092 works on screen, the first-turn hitch (B-091/B-082) is down to at most
one or two frames over 33 ms, and the Link Portal card works on Bunker 1 B1 and B2. One cosmetic finding (B-097). The floor-entry freeze
(B-095, already OPEN PERF) is measured below. The five bat steps re-run is in the NOT VERIFIED list (run started, screenshots not read
by me). Playtest stays OWNER PENDING.

Reviewer: revc7 (built none of slice 1). Build: G13_Dev/verify/game @ d87088bf. All runs windowed, real renderer ("OpenGL API 3.3.0 ...
AMD Radeon TM Graphics"). Driver: tmp/revc7/film6.gd via run6.sh (revc6's modes perf, b085, atlas; new modes card and b092; perf now logs a
wall-clock column, sheets loaded and hi-def jobs). Godot's `delta` is smoothed, so frame times below are wall clock between frames (`wall`).

## Findings
1. COSMETIC (B-097). The waiting alert line draws over the world label "LINK PORTAL" when the portal room sits at the top left of the
   floor (west wing). Steps: `WEST=1 bash tmp/revc7/run6.sh verify b092 b092w network13,practice13`. Seen: b092w/b092-1-waiting-eye.png,
   top left: "Bunker 1 · IFV: Waiting: a vehicle is standing at the portal eye." runs through "LINK PORTAL" (both yellow, same row).
   Expected: the label or the alert stays readable. Both are readable with effort; no play effect.

## Rechecks that PASS
- **B-092 on screen (west eye).** b092 mode, WEST=1 (the west wing is made by the driver's swap, as revc5/revc6). An idle IFV is parked
  (SCRIPTED appear) and given a real `understrike_order` move to the eye: it stops at (-5.5, 8.5), 1.04 from the eye (b092w.out
  "idle stopped t180"). A second IFV is sent A->B with the send command and selected with a real mouse click (selection=[75]). Log:
  `idle t269 order net13_clear/has=54/true` (the departing vehicle sent it away), `dep t269 stage=turn reason='Waiting: a vehicle is standing
  at the portal eye.'`, `t285 stage=final reason=''`, `dep in the mouth t299; idle at (0.98, 8.5) (6.26 from eye)`, idle back at its bay
  (8.5, 2.6) t346, `END t528 ... dep_at=B/B1 trips_left=0`. On screen: b092-1-waiting-eye.png shows the alert line with the true reason at
  the tick it is set; b092-1b-network-page.png (a few frames later, J pressed) shows the card line "On its way to Bunker 2 · Waiting: a
  vehicle is standing at the portal eye." and the Network page "1 trip, Cancel Trip IFV > 2, to portal". Eye crops (sheet-b092eye.png, 2x):
  idle at the eye, it drives off, the sent IFV turns in and goes into the mouth; no overlap of the two hulls.
- **Stutter, d87088bf (perf mode, B1 portal floor B3, 10 SCRIPTED extra vehicles, real move orders).** Wall clock:
  | run | first turn worst | p99 | frames >33 ms | >50 ms | whole run after entry >33 / >50 |
  |---|---|---|---|---|---|
  | perf_off (sim thread off) | 38.16 ms | 26.22 | 2 | 0 | 4 / 0 |
  | perf_on (sim thread on, .bat default) | 33.34 ms | 26.26 | 1 | 0 | 2 / 0 |
  Earlier pair (delta only, before the wall column): off turn1 delta worst 59.56 p99 34.72, 9 >33; on worst 38.36 p99 25.00, 2 >33
  (perf_off_a.out, perf_on_a.out; another Godot of mine was not running, other agents' may have been). revc6 on f09a8a6a: worst 100, p99 50,
  14 >33. B-091 condition (hitch on first turn) is met: no frame over 50 ms in the four runs after entry except the entry itself.
- **Pop and ghost while built-ahead frames land.** perf_shots (SHOTS=1; the shots themselves cost ~140 ms each, not counted): frames
  205-212 have hi-def frames landing (hdf 40 -> 74, 4 jobs running) and 9-12 floor stand-ins pending; 226 settled (sheet-pop.png, 2x): same
  art, same size, no ghost, no double outline, no wrong facing row. Crowding past the bay limit is my SCRIPTED setup.
- **Link Portal card on Bunker 1 B1 and B2 (real clicks).** card mode: B1 card has no Link Portal button at the top level; a real click on
  "Dig Plans" shows it ("Link Portal 400cr 90or 100tb"). Real click: plan_mode `{}` -> `{ "kind": "wing", "template": "portal" }`, button
  tinted (1.0, 0.86, 0.5). Banner "DIG PLAN · Link Portal · click the rock behind a back wall to place it · right-click or Esc to finish",
  walls cut away; hovering the floor shows a green 4x? ghost behind the north back wall with "400cr 90or 100tb · about 36 s" (sheet-card.png).
  Esc: plan_mode `{}`, walls back, bunker view stays open. B2: same (the card stayed on Dig Plans across the floor switch). Timber is 1/4.
- **West emerge (revc6 b085w, 2x, sheet-west.png).** The arrival comes out of the mouth on the west axis and drives off into the room; the
  departing IFV waits at the eye and goes in at t337 after the mouth is clear. Hull overlap at the eye: the driver teleports it there.
- **Atlas, G12 vs G13 (revc6 atl12/atl13, sheet-atlas.png, 2x).** Same path, same facing per frame, same art: in the moving frames (at-0010
  east, at-0090 west) the cutter/cab end leads in both builds; stopped frames match. G13 = G12 here.
- **B-085 reason (revc6 b085n2/whole-waiting8.png).** That frame shows no alert and nothing selected, so the text is not on screen there.
  revc6's driver stepped the world itself (mv.speed 0 + w.step), which I think bypasses the HUD's event handling. The same `_say` path
  (Network13TripWaiting) shows on screen at once in my real-loop b092 film, so I count the display path as working (see NOT VERIFIED).

## Measured for B-095 (already OPEN PERF, not a new bug)
- Floor entry to B3: `under_switch.enter` alone takes 266.4, 292.3, 209.8, 208.0 ms on the main thread (four runs), loading 15 sheets
  (194 -> 209) inside the call and 8 more (-> 217) before the next frame; first frame after: delta 134-146 ms, then 38-62 ms. A first entry
  freezes the game for at least about a quarter of a second.

## NOT VERIFIED
- Five bat steps on d87088bf (play5.gd part rv4 via run_play.sh from verify/game, the bat's own arguments): run started (tmp/revc7/play,
  play.out), screenshots not read at full size by me.
- "Coming out of the portal" text on screen with the real game loop (only "standing at the portal eye" was filmed on screen).
- West wing in b092: the room's cable (red/green line to the blue box) is drawn over the sent IFV where it crosses the room near the door
  (eye-0029/0031, z-b092-room.png). The west wing is the driver's swap of a north wing, so this may be my driver's geometry, not the game;
  needs a portal dug on a west back wall by hand to tell.
- revc5 atlas_trip compare: sheet made (tmp/revc7/sheet-atlas-trip.png), not read.
