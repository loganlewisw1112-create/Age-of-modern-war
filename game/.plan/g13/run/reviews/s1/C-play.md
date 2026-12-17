Verdict: INCOMPLETE (handed off at the guard nudge; no ACCEPT/REJECT given). Playtest stays OWNER PENDING.

| Step | Result | Picture (RUN/evidence/s1/revc1-run2/) |
|---|---|---|
| 1 See both bunkers (B, switcher, J) | PASS with minor findings (switcher buttons read "1" "2", not "Bunker 1/2") | revc1-02-s1-B-opens, 03-s1-bunker2, 04-s1-network |
| 2 Connect (B3, C, bore, link opens by itself) | PASS with a blocking finding F1 (false red "Paused" at bore start) | 05-s2-B3, 06-s2-connect-hover, 07-s2-after-C, 08-s2-C-again, 09-s2-leviathan-selected, 10..15 surf-boring, 16-s2-link-open |
| 3 Build Atlas (N), select, U | PASS (Atlas trained in ~36 game s; Send to Bunker 2 on the card) | 23-s3-borers-page, 24-s3-atlas-tooltip, 26-s3-atlas-ready, 27-s3-atlas-selected, 28-s3-after-U |
| 4 Watch it cross | PASS by log (to_portal -> in_link -> to_bay -> "Bunker 2 · B1: MB-12 Atlas arrived."); trip shown once on Network page. Drive-in at B3 portal NOT photographed (driver missed it) | 29..34 |
| 5 Cave-in, turn back, Reopen, resend | PASS with minor findings F3-F5 | 35..50, 56-s5-ifv-arrived |
| 6 Line Link from Bunker 2 | NOT RUN: after the menu save/load the switcher row was gone (F2), so Bunker 2 could not be reached by the switcher; a second run (part s6, no save/load) was stopped at handoff | 57-s6-atlas-b2 (shows the missing switcher) |

Driver: RUN/tmp/revc1/play.gd (real mouse warp + push_input clicks, Input.parse_input_event keys, main.tscn with the .bat's options, speed set with the 3x button). No sim state set by hand; the camera is centred with center_camera_on for surface shots (view only). Log: RUN/evidence/s1/revc1-run2/play-main.log, raw RUN/tmp/revc1/run2.out. .bat launch from C:\Users\logan: match loaded (RUN/evidence/s1/revc1-bat-launch.png).

## Findings (game unless stated)
- F1 BLOCKING (wrong message). Step 2: press C on B3. At once the portal label shows red "Boring 0/30 tiles · Paused: the Leviathan is not at the portal." and an alert "Link Bunker 1 - Bunker 2 Paused: the Leviathan is not at the portal. Next: Resume Bore (C)." while the Leviathan is visibly at the portal face (07, 08; log t118). The bore actually ran (9/30 by shot 09, open at t1417). The pause text lasted ~4 game s and the card offered "Resume Bore". Cause not traced (links13/network13 bore pause check runs before the Leviathan arrives).
- F2 BLOCKING (broken control). Esc -> Save game (slot 1) during a trip, Resume, Esc -> Load game (slot 1). The trip resumes correctly (in_link, IFV arrives), but the bunker header then reads "BUNKER · 3/15" with no name and no switcher buttons (57 vs 03), so the player cannot switch bunkers; the Network page hotkeys were empty too (log "HOTKEY TEST page network keys []"). Likely cause: presentation/hud/bunker_stack.gd:76-77 g13() = not bunkers.is_empty(), and the bunker list is not refilled after a load. Not checked whether F9 quick-load does the same.
- F3 minor. The cave-in alert is raised twice with the same text (t3438 when held, t3640 when it turns back): not grouped. Text shows the raw id: "blocked by a cave_in at tile 18".
- F4 minor (doc vs game). SLICE1_PLAY says the cave-in is "about a third of the way"; it hit tile 18 of 30 (60%). practice13.gd:17-18 has CAVE_IN_PERCENT 30 and CAVE_IN_AT 60 side by side.
- F5 minor (doc vs game). SLICE1_PLAY step 3 says the Atlas is the only thing the workshop builds besides infantry; the Borers page lists all 12 borers (23).
- F6 minor. Pause menu shows yellow "Save system pending: save and load are disabled." while Save and Load are enabled and work (53, then "Saved." in 54). presentation/menu/pause_menu.gd:95-101. Not checked whether G12 shows it too.
- F7 minor. Selected Leviathan card says "Ready" while it is boring (09).
- F8 minor. "Connect to Bunker N" title wraps so the number falls to line 2 under the C badge: "Connect to Bunker / 1 / 30 tiles" (03, 06).
- F9 minor/unclear. After load, B opened Bunker 1 B1, not the last bunker used.
- Refusals seen and plain: "The Leviathan is already boring this link." (C again), "There is no open link to Bunker 2." (U while blocked, also on the greyed Send tooltip), "This floor already has a room." (module hotkeys on a built floor), "This machine is too big for the lift..." (L with Leviathan).
- Infantry (point 6): with real "Send a Squad Here" to Bunker 1 B3 the four riflemen (ids 49-52, real barracks squad) ARE in the floor view's drawn unit list; they stop at the stair landing (ufp ~3.9,10.9), not at the portal, so sorting against door/gantry/booth is NOT VERIFIED. The earlier "counted not drawn" shot most likely came from a made-up unit.
- Driver faults (mine, not the game): run 1 was killed by my own cleanup job; a lambda error (f.vehicles) cost 120 s in step 3; drive-in sequence at B3 was missed; extras after load ran without a switcher.

## Taste
- G12 tutorial objectives panel ("Build a Barracks...") and "Our units are under attack!/Friendly fire!" alerts sit over the practice.
- Clearing a cave-in shows no crew or rubble work at the portal (seq/clearing-*).
- Atlas reads as a pale cylinder at floor scale; not judged closely.

## Pictures opened
revc1-bat-launch.png; contact sheets of revc1-run2 shots 01-58 (tmp/revc1/sheetA-D.png); zoom crops of 03, 07, 37, 38, 47, 50, 53, 54, 57 and 8-frame strips launch-mid, clearing, atlas-arrived-b2, squad-portal, open-idle (tmp/revc1/zoom1.png). Not opened: shots 59-64 (surf lining, which never started), all x-* extras shots, seq launch-start, blocked-portal.

## Still undone (points 1-9)
- 1: step 6 not played; drive-in at the B3 portal not photographed.
- 3: cancel a trip, two vehicles at once, line before the cave-in: not done (extras ran after F2 with no switcher; box selection came back empty). Q/E rotation done on the surface (four views, boring/open/blocked).
- 4: portal states dig, shell, fit, service, waiting, collapsed, severed-with-trip NOT looked at; seen: launch, open, blocked.
- 5: frame strips are too small to judge belt/fan/beacon/doors/booms; NOT VERIFIED.
- 6: see above.
- 7: lined and collapsed surface line not seen; boring/open/blocked seen near+far, 4 rotations.
- 8: 15-floor stack, dig-page Link Portal icon, long Network rows: not looked at.
- 9: G13-off bunker view vs ../../base/game: not done.
