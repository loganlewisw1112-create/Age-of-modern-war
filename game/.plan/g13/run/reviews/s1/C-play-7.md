# C-play-7: G13 slice 1 play review (revc8)

**Verdict: INCOMPLETE, no blocking finding so far (the owner list is ACCEPT; the four "what changed" checks are only partly done).**
Stopped early on a guard nudge at call 52. The owner's "What the owner does" list (steps 1-6, two trips, quick save/load and menu save/load
mid-trip) passes on screen at c11f6cab. Two-each-way traffic and the B-108 surface stutter check are NOT VERIFIED (see below). One cosmetic
bug logged (B-113). The playtest stays OWNER PENDING.

Reviewer: revc8 (built none of slice 1). Build: G13_Dev/verify/game @ c11f6cab ("G13 s1: B-110/B-111/B-109 facing far rule and clears;
B-108 surface warm never waits"). All runs windowed, real renderer, APPDATA = RUN/tmp/revc8/appdata (Godot/app_userdata made there).
Drivers: tmp/revc8/play5.gd (revc7's driver, unchanged) via tmp/revc8/run_play.sh; tmp/revc8/play8.gd (play5 + part rv8: wall-clock
frame times, drawn facing vs travel, waiting words with hall facts, traffic loop); tmp/revc8/play8b.gd (play8 + lift fix + part low8, not run).

## Step table
| # | Step | What I did | What I saw | Screenshot | Result |
|---|---|---|---|---|---|
| 0 | .bat | Read PLAY_G13_S1.bat | `set "GAME_DIR=%~dp0game"`, checks `%GAME_DIR%\project.godot`, `cd /d "%GAME_DIR%"`, starts Godot with `--autostart ... network13,practice13`. Only the Godot exe path is fixed (winget path, with an install hint). No hard-coded game folder. Not double-clicked: the bat itself was not launched (budget); the driver runs the bat's arguments from verify/game. | - | PASS by reading; launch NOT VERIFIED |
| 1 | See both bunkers | B, hover switch buttons, switch to 2 and back, J | Bunker 1 B1 workshop; hover "2" shows "Open Bunker 2."; Bunker 2 B1 with LINK PORTAL, "Connect to Bunker 1" greyed; Network "2 bunkers · 0 links · 0 trips", Bunker 1/2 3 floors | tmp/revc8/play/rv4-02,-04,-05,-06 (sheet sh/a.png) | PASS |
| 1b | Refusal before link | IFV on B1, U | red "There is no open link to Bunker 2.", Send to Bunker 2 greyed | rv4-11 (sh/b11.png) | PASS (B-113 cosmetic: room label over the IFV) |
| 2 | Connect | B3, Leviathan, C | "Boring 0/30 tiles · The Leviathan is moving into place"; Network "Link 1-2 Boring 1/30"; later "Link Bunker 1 - Bunker 2 is open." | rv4-13,-16,-21 (sh/b.png) | PASS |
| 3 | Send a borer | B1, N, Atlas, U | "Trained: MB-12 Atlas"; card "On its way to Bunker 2 · driving to the portal" | rv4-24 (sh/b.png) | PASS |
| 4 | Watch it cross | J during trip; Bunker 2 B1 | Network "Cancel Trip Atlas > 2, in link 11%"; "Bunker 2 · B1: MB-12 Atlas arrived."; Atlas on Bay 1 of Bunker 2 (sh/b2atlas.png) | rv4-25,-28 (sh/c.png) | PASS |
| 5 | Cave-in | IFV U, J, Reopen Link, U again | One alert "Link Bunker 1 - Bunker 2 blocked by a cave-in at tile 18. 1 vehicle stopped. Next: Reopen Link (J)."; Network "Reopen Link L1-2: Blocked", "Cancel Trip IFV > 2, held"; IFV back on Bunker 1 B1; one click on Reopen (t3752) -> 70 ore spent (7700->7630), "open again" t4160 (408 ticks, ~20 s); IFV then "Bunker 2 · B1: IFV arrived." | rv4-29,-30,-34,-35 (sh/c.png, sh/d.png) | PASS |
| 6 | Line Link | Bunker 2 Atlas, Line Link | "Lining 0/30 tiles", then "Link Bunker 1 - Bunker 2 is lined: it cannot collapse.", "LINED LINK" | rv4-36,-38,-39 (sh/d.png) | PASS |
| x | Two trips together | IFV + Atlas shift-selected, U | "Sent 2 to Bunker 1: IFV, Atlas."; "Cancel 2 Trips"; both arrive Bunker 1 B1 (t6504) | rv4-41,-42 (sh/e.png) | PASS |
| s | Quick save/load mid-trip (F5/F9) | boring, trip (Atlas 9 tiles in), wait | each load: net state same, trip resumes; Atlas arrives B2 t2880; after load the view opens Bunker 1 B1 | rv4-18,-27,-45 | PASS (tick/hash differ because the game runs 30 frames unpaused before the compare; driver, not a bug) |
| m | Menu save/load mid-trip | IFV in link, Esc menu Save, Resume, Load | "Load game (slot 1)"; net and units same; Network "IFV > 2, in link 21%"; floor clean, no ghost IFV; IFV arrives Bunker 2 B1 t6891 | rv4-46..-49 (sh/e.png) | PASS |
| d | Dig page portal card | B2, G, Link Portal | shots taken, not read by me | rv4-50..-52 | NOT VERIFIED |

## Findings
1. COSMETIC (B-113). The world label "VEHICLE WORKSHOP" is drawn across the damaged IFV parked on Bay 1 of Bunker 1 B1, the vehicle the owner
   selects in steps 1 and 5 (rv4-02, rv4-11; crop sh/ifv.png). Readable, no play effect.
2. Waiting words in the two-trip run flip within 2 s: Atlas "driving across the hall" t5836 -> "goes first across the hall" t5865 -> "driving
   across the hall" t5878 (play/play-rv4.log ALERT lines; rv4-42 shows the first one, wrapped onto two lines, readable). Whether each is true
   at its tick is NOT VERIFIED (no hall facts logged in that run). Possibly B-104 behaviour; not logged as a new bug.
3. Facing (data, rv8 run, drawn face vs travel from ufp deltas per frame; sim facing matched travel in every OFF line, so the convention holds):
   9 OFF frames in the whole run, each the first tick of a move from rest with the path behind the hull (e.g. `OFF face-180 #48 drawn=0.79
   travel=-3.04 off=141deg at (8.285, 2.579)`, one tick, about 0.2 tile from (8.5, 2.6)). After that tick the hull follows the path (no
   further OFF lines in face-180, face-home, face-leave, connect). This matches dbg4's figure "IFV >45 deg 0.22 tile (G12 0.21)"; not logged.
4. Leave and come back (B-109): IFV given a 1.8-tile move, V pressed at once, B pressed after it stopped unseen: first drawn frame
   `FW #48 drawn=3.142 sim=3.142 diff=0.0deg` (the frame before has no face yet). PASS.
5. First floor entry, wall clock (rv8, windowed, B pressed 6 s after match start): flip frame 263.9 ms, then 37.3, 16.4, 16.5 ms
   (first rv8 attempt: 193.4 / 188.0 ms); key->flip 50-82 ms; a second hitch about 0.4 s later on the floor ("SLOW floor-idle 163.5 ms",
   137.3 ms in the other attempt). Re-entries: 59.3 ms (face-return), 38.9 ms (entry-after-lower). B-106 (deferred) says ~110 ms; the windowed
   number here is higher. Data for B-106, not a new bug. Another agent's Godot may have been running.

## NOT VERIFIED
- Launching the .bat itself (read only).
- Tunnel-mouth traffic, two vehicles each way (rv8 reached "link open" t5725 and was stopped on the nudge before the traffic step).
- Truth and readability of "driving across the hall" / "goes first across the hall" / "driving clear of the portal eye" with hall facts.
- Surface stutter while lowering a new unit type (B-108): my rv8 lift command lacked floor_id ("Select an excavated floor."), nothing was
  lowered; fixed in tmp/revc8/play8b.gd part low8, not run. The surface frames I have are with nothing lowering.
- Dig page portal card shots rv4-50..52 and the CLICKALL shots not read.

## revc9 addendum

Reviewer: revc9 (built none of slice 1). Build G13_Dev/verify/game @ c11f6cab (`git log -1` = c11f6cab). Windowed, APPDATA = RUN/tmp/revc9/appdata.
Driver: tmp/revc9/play9.gd (revc8's play8b.gd plus three driver fixes, below) via tmp/revc9/run_play.sh. Stopped on a guard nudge at call 38.

**Verdict: REJECT.** One new major motion finding (B-117: the B-110 "fraction of a tile" rule fails at 3x speed on trip starts), and the
two-each-way traffic check is still NOT VERIFIED (driver fault, below). Nothing else blocking. Owner playtest stays OWNER PENDING.

### Driver fixes (play9.gd)
1. The lift floor is the first EMPTY floor. revc8's pick (first floor with a free arrival bay, as hud._us_index) chose Bunker 1 B1, where the
   IFV stands, and the sim refused: `LOWER mbt preview=Return the vehicles on this floor first.` (tmp/revc9/l8/play-low8.log :13, :22). Nothing
   was lowered in l8, so revc8's and my first numbers measured no lift.
2. The scripted spawn runs in its own phase `spawn-<def>`, kept out of `lower-*`.
3. `_shot`/`_crop` reset the frame clock after `save_png`. In l9 every >33 ms `lower-*` frame was the screenshot save: `SHOT rv4-02-lower-mbt-arrived.png`
   at f1299, then `SLOW lower-mbt 224.3 ms` at f1300; the same for the truck (92.3 ms) and for revc8's l8 figures (119.3, 167.5 ms).

### F1. B-108 surface stutter: PASS
Run l9b, part low8. At launch (04:20:32) no other Godot was running: only mine (34128/35440). When it ended another agent's Godot (32612/12712)
was running; its start time is not known. Log tmp/revc9/l9b/play-low8.log:
- `LOWER mbt now at Bunker 1/B2`, `LOWER logistics_truck now at Bunker 2/B1` (both new types for those bunkers).
- `FSTAT surf-base-mbt frames=241 worst=19.3`, `FSTAT lower-mbt frames=466 worst=21.2 >33=0 >50=0 mean=16.6`, `FSTAT after-lower-mbt worst=20.2`.
- `FSTAT surf-base-logistics_truck worst=22.4`, `FSTAT lower-logistics_truck frames=476 worst=25.4 >33=0 >50=0 mean=16.7`, `after-lower worst=21.5`.
- Worst surface frame while a new type is lowered: 21.2 ms (mbt) and 25.4 ms (truck), within 3 ms of the idle baseline. fx53 measured 19-21 ms.
- Same run: first entry `flip frame 53.4 ms` then 28.7, 18.5, 17.9; `entry-after-lower` 30.0 ms. The floor-idle hitch 0.4 s after entry that revc8
  saw (137-164 ms) was a screenshot save; with the save excluded the worst is `floor-idle worst=38.6`.
- Also seen (r9, 3x speed): `SLOW atlas 386.3 ms` at `ALERT: Trained: MB-12 Atlas` t2424, while viewing Bunker 1 B1, the first Atlas on the viewed
  floor. One frame. Not logged: it may be B-106/B-108 territory (floor side, not surface); orch to decide.

### F2. Traffic two each way: NOT VERIFIED (driver fault, not a game bug)
Run r9, part rv8 (tmp/revc9/r9/play-rv8.log; I skipped rv8's own lowering step, which low8 covered, because a lowered truck would take a Bunker 2 B1
portal-floor bay). The driver's second Atlas order did not register: one `Trained: MB-12 Atlas` (t2424) only, then `WAIT TIMEOUT 300s: atlas2 built`
at 3x speed. Meanwhile the Machine AI attacked (`Base under attack!` from t14736), `Raiders occupied Bunker 1 · B1` t16221,
`Lost: UNDERSTRIKE Bunker Entrance` t16488 with `link76{severed ...}`, and `Match ended: Team 2 wins.` t20590. `TRAFFIC end: trips=0`.
No traffic trip was sent, so no TRAFFIC/STALL data. Waiting-word truth and "a vehicle is driving clear of the portal eye" stay NOT VERIFIED.
WORDS lines that did appear match their hall facts: `WORDS trip89 'Stopped: the link is blocked ahead (cave-in). Waiting.'` (t3336) and
`'Turned back: the link is blocked.'` (t3536) during the cave-in step.
Rerun: in play9.gd `_rv8`, after the `ifv arrived B2` wait, go to Bunker 1 B1, N, click the Atlas card, N, then wait for atlas2; then
`cd RUN/tmp/revc9 && bash run_play.sh rv8 r9b`.

### F3. Facing at 3x speed: B-117 (major, motion)
r9 ran the trips at 3x (`speed button 2 -> speed 3.0` t414). revc8's `_face_track` (drawn hull from the floor sprite vs ufp travel per frame):
- IFV #48, sent to Bunker 2 after the cave-in, one continuous drive: `OFF trip2-cavein #48 drawn=-0.73 travel=-3.04 sim=-3.04 off=132deg at
  (8.070145, 2.557014)` t4237 ... `OFF trip3 #48 drawn=-2.32 travel=2.63 sim=2.63 off=76deg at (5.6, 3.0)` t4250: 14 ticks in a row, about 2.5
  tiles, drawn more than 45 deg off travel the whole way. FACE `trip3|48 ifv dist=1.73 drawn>45=1.73 worst=102deg sim>45=0.00`,
  `trip2-cavein|48 ifv dist=4.65 drawn>45=1.30 worst=132deg`.
- Atlas #86 leaving its workshop bay for trip 1: `OFF atlas #86 drawn=0.79 travel=-3.04 off=141deg at (12.26119, 2.576119)` t2456 ...
  `OFF trip1 #86 drawn=2.26 travel=3.14 off=51deg at (10.82499, 2.5)` t2468: 13 ticks, FACE `atlas|86 a_mb_atlas dist=1.44 drawn>45=1.44 worst=141deg`.
- At 1x in the same run the B-110 case holds: `FACE face-180|48 ifv dist=3.41 drawn>45=0.22`, face-home 0.22, face-leave 0.22, connect (Leviathan) 0.22.
- The drawn hull turns about 0.11 rad a tick while the sim drives about 0.22 tile a tick. sim facing matched travel on every line.
B-110's requirement ("no drive of more than a fraction of a tile at more than 45 deg to the hull on any start") fails at 3x. Cause not traced
(suspected: presentation turn paced per frame while the sim advances faster). Not checked on screen; data from the driver's sprite read.

### F4. Lift floor pick (not logged, for orch)
hud.gd:1280-1285 (`_us_index`, G13 on) picks the first floor with `arrival_free > 0` for the surface "Lower Nearby Vehicles", but
understrike11.gd:1077-1078 refuses any floor that holds a vehicle. In practice13 (IFV on Bunker 1 B1, B2 empty) lowering from the surface would
be refused though B2 is free. G12 has the same mismatch (base hud.gd:1263 `size() < 2` vs base understrike11.gd:1077). Shown only through the
driver's copy of the pick rule (l8 log :12-14); the real button was not pressed. Orch to decide whether to log it.

### F5. Dig page portal card: PASS
tmp/revc8/play/rv4-50..52, Bunker 1 B2: the dig plans row shows `Link Portal 400cr 90or 100tb` (Y); hover tooltip "Link portal: where a bored
link meets this floor. 3-tile door, north wall. 400 credits, 90 ore, 100 timber."; clicked: top line "DIG PLAN · Link Portal · click the rock
behind a back wall to place it · right-click or Esc to finish" and "Move the footprint over the rock behind a back wall and click to place it".
Timber is a quarter of the credits. Word note: the tooltip says "north wall", the page says "the two back walls". Placement was not done in these shots.

### Still NOT VERIFIED
- Traffic two each way, waiting-word truth, "driving clear of the portal eye" (F2).
- Launching PLAY_G13_S1.bat itself (read again: `start "" "%GODOT%" --path . -- --autostart ... network13,practice13`, `GAME_DIR=%~dp0game`).

> ORCH note: the motion bug this addendum calls B-117 is logged in BUGS.md as **B-118** (B-117 there is the lift floor pick, F4; B-119 is the 386 ms first-Atlas frame).

## revc10 addendum

Reviewer: revc10 (built none of slice 1). Build G13_Dev/verify/game @ 9bda4cec (`git log -1`: "G13 s1: B-118 a trip vehicle driving its floor
path turns with it"). Windowed, APPDATA = RUN/tmp/revc10/appdata. Driver tmp/revc10/play10.gd (revc9 play9.gd + fixes below) via tmp/revc10/run_play.sh.
Stopped on a guard nudge at call 53; finished the write-up only.

**Verdict: ACCEPT** (with two new minor bugs, B-121 and B-122, neither blocking). Traffic two each way runs clean, the waiting words are true,
B-115, B-118 and B-119 hold on screen or in the driver data, and the .bat opens the practice. B-116 and "driving clear of the portal eye" were not
seen. **Owner playtest: OWNER PENDING.**

### Driver changes (play10.gd), and why
1. The second Atlas is ordered after trip 3 (go to Bunker 1 B1, N, click the Atlas card, N), as revc9's handoff said. In r10 the click registered
   but the game refused it: `ALERT: UNDERSTRIKE Bunker Entrance production blocked: supply cap reached (build a Logistics Depot)` (r10 log t4670).
   That, not the click, is why revc9 never got a second Atlas. The Machine AI then destroyed the base (`Lost: UNDERSTRIKE Bunker Entrance` t16488,
   `Match ended: Team 2 wins.` t20590), as in r9. Logged as B-122.
2. r10b and r10c start the match the way the skirmish menu would, with two real menu options, Supply cap = High (rules_g12_supply "high") and AI
   difficulty = easy. Everything else comes from the same --autostart-* arguments, through main's own _apply_autostart_g3, then main.start_match(cfg).
   Startup line: `PL revc10 menu start supply=high ai=easy network13=true practice13=true ok=true`. No game code changed.
3. Traffic send order (r10c): Bunker 2's pair goes first (shift-select, U). Bunker 1's pair is then sent with U again every 3 s while the game refuses.
   In r10b, sending Bunker 1's pair first got a true refusal for the Leviathan, `Bunker 2 has no free vehicle bay on B1, its portal floor.`, while
   Bunker 2's two still stood in their bays and atlas2 was on its way.

### Owner steps (docs/g13/SLICE1_PLAY.md)
| # | Step | Status at 9bda4cec | Evidence |
|---|---|---|---|
| 0 | Double-click PLAY_G13_S1.bat | PASS. `Start-Process cmd.exe /c PLAY_G13_S1.bat` with APPDATA=RUN/tmp/revc10/appdata: cmd 16080, then Godot 25548 (parent 16080, `--path . -- --autostart ... --autostart-options=network13,practice13`). The window "RTS: Age of Modern War (DEBUG)" shows Stage 10, ORE 8100, POP 16/20, two bunker entrance hatches and a Bunker button. Godot 25548 was stopped by PID. user:// went to tmp/revc10/appdata/Godot/app_userdata. | tmp/revc10/bat_launch.ps1, tmp/revc10/bat/bat-shot.png |
| 1 | See both bunkers (switcher, J) | not replayed at 9bda4cec; PASS at c11f6cab (revc8). The driver's switcher clicks work (`switcher click Bunker 2 -> now Bunker 2`). | r10b log |
| 2 | Connect (B3, Leviathan, C) | PASS. `WAIT ok: link open`, `Link Bunker 1 - Bunker 2 is open.` | r10 t1722, r10b, r10c |
| 3 | Send a borer (N, Atlas, U) | PASS. `Trained: MB-12 Atlas` t2411 | r10b |
| 4 | Watch it cross | PASS. `Bunker 2 · B1: MB-12 Atlas arrived.` | r10 t3108 |
| 5 | Cave-in, Reopen, IFV again | PASS. `WORDS trip89 'Stopped: the link is blocked ahead (cave-in). Waiting.'`, `'Turned back: the link is blocked.'`, one cave-in alert, `link reopened`, `Bunker 2 · B1: IFV arrived.` | r10 t3354-t4643, r10b |
| 6 | Line Link (optional) | not replayed at 9bda4cec; PASS at c11f6cab (revc8) | - |
| - | Tooltips / plain refusals / each vehicle once | Refusals seen are plain and true (supply cap, no free bay, lift). One unclear surface refusal: B-121. | below |

### F1. Traffic two each way: PASS (r10c)
tmp/revc10/r10c/play-rv8.log, 1x speed. The cast was atlas2 #94 and the Leviathan #53 on Bunker 1, and the Atlas #85 and IFV #48 on Bunker 2.
Four trips, 95 to 98, were live together (`TRAFFIC sent: ... trip95{ifv at_portal} trip96{a_mb_atlas in_link} trip97{? to_portal} trip98{? to_portal}`).
All arrived: `Bunker 1 · B1: IFV arrived.` t6056, `Bunker 2 · B2: MB-12 Atlas arrived.` t6058, `Bunker 1 · B2: MB-12 Atlas arrived.` t6240,
`Bunker 2 · B1: MB-10 Leviathan arrived.` t6333. `TRAFFIC end: trips=0`. No STALL line. r10b (three vehicles, 1 + 2) also ended clean with no STALL.

### F2. Waiting words (A36): true; "driving clear of the portal eye" NOT SEEN
Each WORDS line was checked against the hall facts logged on the same line, in r10b (6 lines) and r10c (14 lines):
- "another vehicle is driving across the hall": another vehicle has an order in that hall (e.g. r10c t5338 `#48(12.4,2.4)oto_po`).
- "another vehicle goes first across the hall": the other is at its turn stage, ahead in A36 order.
- "a vehicle is turning in front of it": a vehicle is at (9.5,-2..0.8) turning at that mouth.
- "another vehicle is in the mouth": another trip is in_link at pos 72-2280.
Every line went `''` when the wait ended. "a vehicle is driving clear of the portal eye" did not occur in either run. Word frames
tmp/revc10/r10b/words-strip.png (from r8-words-1..6-alerts.png) show the same lines on screen.

### F3. B-115: PASS on screen. B-116: NOT VERIFIED
- B-115: r10b words-strip rows 4-5, `Bunker 1 · IFV: Waiting at the portal: a vehicle is turning in front of it.` and `... another vehicle is in the mouth.`
  The IFV was on trip 96, Bunker 2 to Bunker 1, waiting at Bunker 1's mouth (hall facts: atlas2 #94 turning at Bunker 1). The line names the bunker where it waits.
  Rows 1-3, `Bunker 2 · MB-12 Atlas: Waiting ...`, came while it waited at Bunker 2.
- B-116: no trip was cancelled by the system in any run (the Leviathan refusal is an order-time refusal, not a trip end), so "trip cancelled" was never shown.

### F4. B-117 surface "Lower Nearby Vehicles": half PASS. New B-121
tmp/revc10/l10/play-low10.log (part low10, practice start, 1x). SCRIPTED: only the surface vehicles were spawned at Bunker 1's entrance, as in revc9's _lower.
- IFV on B1, B2 empty, Leviathan on B3. A real click on the entrance gave `selection [39]` and the card `Lower Nearby Vehicles tip='Floor B2 · 0 vehicles parked'`.
  Pressing it gave `LOW10 mbt #73 now at Bunker 1/B2`. PASS (rv4-01, rv4-02).
- No free floor (a truck spawned with B1, B2 and B3 all holding a vehicle): the button is greyed, with tooltip `Floor B3 · 1 vehicles parked / Unavailable:
  Return the vehicles on this floor first.` and hint `Return the vehicles on this floor first.` (rv4-03-low10-b-card-hover.png). The card gives a reason,
  but only B3's, and "this floor" is unclear from the surface. 747760f8's "No floor can take them. B1: ... B2: ... B3: ..." is set only in the pressed
  handler, and the card refresh disables the button first, so that text never shows. Logged B-121 (minor, words).

### F5. B-118 trip facing: PASS
Measured by `_face_track` (drawn sprite face vs ufp travel per frame).
- Every trip drive is now one or two frames off at a start from rest: trip1 Atlas 0.00 (worst 16-17 deg), trip3 IFV 0.00 (r10, r10b), traffic|85 0.00, traffic|94 0.00.
- Each traffic-send start is at most 0.24 tile. #94 has two starts of 2 frames each, t5354 and t5504, so 0.48 in total.
- revc9 measured 1.30-1.73 tiles over 13-14 frames at c11f6cab.
- One data point over 0.3: at 3x, `trip1|48 ifv drawn>45=0.43` (r10b) is a single frame in which the sim moved two ticks (a make-way drive start).
  At 1x every start is at most 0.24.

### F6. B-119: PASS
r10b: no SLOW frame at `Trained: MB-12 Atlas` (t2411). The second Atlas frame is `SLOW atlas2-build 34.2 ms` (t5305); revc9 had 386.3 ms.

### F7. Other
- Practice supply (B-122, minor, owner decision): practice13 starts at POP 16/20 with no depot, so the owner cannot train a second Atlas.
- face-home in r10: one OFF frame covered 0.65 tile because a screenshot save made the sim advance 3 ticks in that frame. A driver artefact; r10b gives 0.22.

### NOT VERIFIED
- B-116 "trip cancelled" on screen (no system cancel happened).
- "a vehicle is driving clear of the portal eye" (did not occur).
- Owner steps 1 and 6 at 9bda4cec (PASS at c11f6cab only).
- The owner's own playtest: OWNER PENDING.
