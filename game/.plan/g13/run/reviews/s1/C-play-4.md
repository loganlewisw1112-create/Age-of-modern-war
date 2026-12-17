# C-play-4: G13 slice 1 play review (revc5)

**Verdict: ACCEPT for play (no blocking finding).** One minor art finding (F1, B-088) and one driver note. The review stopped at the guard
nudge (call 51); the NOT VERIFIED list below is the remaining work. Playtest stays OWNER PENDING.

Reviewer: revc5 (built none of slice 1). Tree: G13_Dev/verify/game @ 74ee89da (clean, `git status` empty). All Godot runs are
windowed with the real renderer (no --headless; logs show "OpenGL API 3.3.0 ... AMD Radeon"). Drivers in RUN/tmp/revc5/:
play5.gd + run_play.sh (revc4's play4.gd, real keys and clicks; revc5 fixes: pause menu opened by the HUD "[Esc] Menu" button,
click-all lists the Network page after opening it), film5.gd + film.sh (revc4 film4.gd, SCRIPTED setup; new mode `five`),
drvt5.gd + film_l.sh (fx36 drvt_l.gd). Logs: play/play-rv4.log (run 1), play2/play-rv4.log (run 2 with the driver fixes), f_*.out,
lev_job.out, west_ifv.out, atlas_trip.out. Sheets: z-play-key.png, z-lev-arrive.png, z-lev-jog-2x.png, z-lev-leave-2x.png,
z-west-line-mouth.png.

## Findings
1. MINOR (art, B-088). The Leviathan's screen-horizontal facing (sprite row 7) is drawn as a flat side elevation: drum as a flat
   rectangle, body side-on, no top or three-quarter depth like the neighbouring rows. Seen (a) on the way to the eye while it changes
   lane from the bay column x 8.5 to the eye axis x 9.5 between y -0.8 and -2.35 (lev_job.out "P enter 4 ... uface=-0.983 ... row=7";
   z-lev-jog-2x.png 3rd panel), (b) leaving the eye (z-lev-leave-2x.png top right), (c) parked on its bay after the job (face 2.31,
   z-lev-leave-2x.png bottom right; z-lev-leave.png all 16 frames). Expected: a three-quarter frame consistent with rows 6 and 8.
   At the eye itself there is no flat frame (B-079 passes as written). Steps: `MODE=job EVERY=1 MAXF=400 bash tmp/revc5/film_l.sh
   a_mb_leviathan lev_job`. Art call for ad14: is row 7 an approved elevation or a fault?
2. NOTE, not a game bug (driver faults, fixed in run 2): run 1 found no pause menu ("NO MENU BUTTON Menu": the button text is
   "[Esc] Menu") and its blocked/lined click-alls listed the floor card, not the Network page (play/play-rv4.log t3592, t6931).

## Rechecks that PASS
- Steps 1-5 with real input (play2/play-rv4.log, launch args identical to the bat line): B opens Bunker 1; switcher 1/2 works
  (t100, t107); U with no link: "There is no open link to Bunker 2."; C on the Leviathan bores, link opens by itself
  ("Link Bunker 1 - Bunker 2 is open.", run 1 t1492); Atlas trained on the Borers page and sent with U, drives to the portal,
  through the link, parks: "Bunker 2 · B1: MB-12 Atlas arrived." (run 1 t2858).
- Step 5 / LOG-02a: one alert, full text: "Link Bunker 1 - Bunker 2 blocked by a cave-in at tile 18. 1 vehicle stopped. Next:
  Reopen Link (J)." (run 1 t3136). The IFV is held, turns back, parks on Bunker 1 B1; counted once (one trip id 89 throughout; unit
  lists show IFV #48 once in every SHOT line). Reopen Link: "Crews clear the cave-in: 70 ore, about 20 s." -> "is open again" (t4104);
  the IFV then arrives at Bunker 2 (t4560).
- Launcher: `PLAY_G13_S1.bat` run as is from verify/ prints both [OK] lines and starts Godot with
  `--path . -- --autostart ... network13,practice13` via `%~dp0game` (tmp/revc5/bat-proc.txt; window stopped by its own PID).
- B-069 (mouth): f_twom2.out: #75 enters the link at t264, #76 is held "Waiting at the portal: another vehicle is in the mouth."
  (t267) until t307; frames 108-129 (z-west-line-mouth.png bottom row) show one hull in the mouth at a time.
- B-070 / A33 (several vehicles parking): film5 `five` (NOCAVE): 4 vehicles crossing both ways at once (the 5th could not be parked:
  both floors full), all trips end (END t1086 fin=true), no OVERLAP line on either floor, least gap 0.48 tile; arrivals take free
  floors (WHERE lines B/B2, A/B1, A/B2). Cave-in two-vehicle film f_two_cave: no OVERLAP, least gap 0.23 (A33 tolerance 0.25-0.02).
- B-072: "Sent 2 to Bunker 1: IFV, Atlas." (no ids). Hall queue: one "Waiting: another vehicle is driving across the hall." alert,
  both arrive (run 1 t5801, t6183, t6473).
- B-073 / B-081: the Leviathan's last 2.85 tiles to the eye are on the eye axis x 9.5 with steady 0.8-0.9 tile steps and no snap
  (lev_job.out P enter 5-8); the lane change happens before the door (see F1 for its look).
- B-078: the open west leaf is behind the Leviathan in every arrival and departure frame (z-lev-jog-2x.png, z-lev-leave-2x.png).
- B-079: at the eye the Leviathan holds face -1.571 with a three-quarter frame from frame 8 to the end of the bore.
- B-077 / B-080 (look): moving Leviathan, Atlas and IFV at 2x are opaque and crisp, no floor through tracks or drum, no double
  outline (z-lev-jog-2x.png, z-lev-leave-2x.png).
- Save/load exact hash (film5 SAVECHK, main.save_to/load_from): bore t450, in-link t173, wait t267 ("another vehicle is in the
  mouth"), line t245: each "same_tick=true same_hash=true same_sig=true" at load and again +300 ticks (f_bore_scb.out, f_one_sci.out,
  f_two_scw2.out, f_line_scl.out).
- B-017 pause menu: "[Esc] Menu" -> "Save game (slot 1)" at t6700 (paused, hash 6cdb692c...), Resume, menu "Load game (slot 1)":
  link and unit signatures equal after load (net=true units=true), switcher ["1","2"], the IFV's trip finishes at Bunker 2
  (play2 t6700-t6861). The loaded game resumes unpaused (4 ticks before the read), so tick/hash there are not comparable; exact
  equality is from SAVECHK. Saves went to tmp/revc5/appdata only.
- Network page, every button clicked: blocked state (Bunker 1, Bunker 2, Back act; Reopen Link pressed by the flow with its reason),
  lined state (Bunker 1, Bunker 2 act; "Link 1 - 2 / Open, lined" tip "This link is open and lined: nothing to do." NO CHANGE; Back).
- Dig page: "Link Portal 400cr 90or 100tb" card, tip "Link portal: where a bored link meets this floor. 3-tile door, north wall.
  400 credits, 90 ore, 100 timber." (timber = a quarter of credits). Borers page lists the twelve borers with full reason tips.
- Atlas lining film read at 1x: drives to the eye, "Lining 5/30", "LINED LINK", returns to its bay (f_line, END lined=true).

## NOT VERIFIED
- Hi-def stutter/pop timing when turning or arriving, and the up-to-4-frame stand-in: no frame-time measurement made.
- West emerge (west_ifv/ film made, DONE trip filmed 144): frames not read at 2x.
- Atlas drum-end first compared with G12: atlas_trip/ film made, no G12 film to compare.
- The dig-page Link Portal card click: card unchanged after the click (NO CHANGE in log); placement mode not traced.
- Step screenshots read as a 12-shot contact sheet (z-play-key.png), not one by one at full size.
