Verdict: PENDING (reva2 handed off at the budget nudge, 53 of 75 calls; nothing found so far proves REJECT on its own)

Reviewer: reva2 (built none of it). Code reviewed: clean copy G13_Dev/verify/game at 88421d1a. No code edited.
Revert driver: RUN/tmp/reva2/revert.gd. It swaps the fixed text for the old text in memory (take_over_path before reload), then runs the chosen
tests. Sanity check: an injected print in the reverted links13 ran 3 times (B-003 run). Patches: RUN/tmp/reva2/p_*.txt.

## Proved
- Slice tests at 88421d1a (18 files, 13-suffixed + test_replay12): `RESULT pass=173 fail=0 files=18`, TESTS OK (evidence/s1/reva2-slice-tests.log).
- Fail-first proofs. The control run `patch=none` passes all 9 (evidence/s1/reva2-revert.log):
  - B-003 (links13.gd:436-441 `_tick_severed`): reverted, test_links13::test_b003 and test_net_flow13::test_end_destroyed_... FAIL. Root cause fixed and tested.
  - B-012 (hud.gd has_room line in `_us_index`): reverted, test_orders13::test_surface_lift_skips_... FAIL ("got 0, expected 1"). Fixed and tested.
  - B-016/B-024 sim side (links13.gd `return MOVING` in `_job_check`): reverted, both test_fixes_s1_13 b016 tests FAIL with the old false-pause text. Fixed and tested.
  - B-025 (network_page13.gd:483 group branch): reverted, test_b025_two_selected... and ..._over_two_bunkers... FAIL (evidence/s1/reva2-revert3.log).

## Findings
1. MINOR: the B-007 root-cause line has no regression test. trips13.gd:97-98 `_cut_ahead` no longer checks the state. Reverted to the old
   `String(link.state) in ["blocked","collapsed"]` form, all 50 tests of test_net_flow13, test_cut13, test_trips13 and test_links13 still PASS
   (evidence/s1/reva2-revert2.log). The R16 tests pass because on_entrance_destroyed strands or turns trips at once, so a severed link never asks
   `_cut_ahead`. Read in the code, the state where the line matters is still reachable in principle: a collapsed link being re-bored has
   state "boring" (links13.gd:198) while `cut` stays until `_bore_done` (links13.gd:364-367). Slice 1 has no damage source, so it cannot be
   reached in play now. It will matter in slice 2 (raids on links). Needed: a test with a trip inside a collapsed link during the re-bore.
2. NOT PROVEN, B-009: my revert (old Network13.restore re-added and called from restore_parked_tracking, because a world.gd takeover clashes with
   class SimWorld) left test_save13 and test_net_flow13 12/12 PASS (evidence/s1/reva2-revert-b009.log). An injected print in the inner loop never
   fired, so either test_save13's load path (test_save13.gd:151 `SimWorld.from_dict`) does not reach it in my patch, or the test does not build the
   B-009 state (a bunker dropped from tracking during a trip). Next reviewer: check whether test_save13 fails against 4218dac6^.
3. TEST CHANGE TO JUDGE (fx6, test_portal_motion13.gd:249-276): the old "wide vehicle sides kept" block existed only in the working tree before
   a24e7043. Git has no copy. Only fx6's word (handoff/fx6.json) and evidence/s1/fx6-failfirst-lev.log describe it. The new block asserts that an
   oversize vehicle shows only through the round opening (portal_view13.gd:324-328). This contradicts the test's own heading (line 249: "only the
   wall hides anything. Every point of a vehicle in front of the wall's plane is kept"): a Leviathan wider than the ring loses its parts in front
   of the wall outside the circle (= B-031, owner decided a bigger ring, fx7 at work). My judgement: the old check was right in principle
   (nothing in front of the wall may be cut), and the new one encodes the opposite fault. Once the ring is sized per A21, the wide-vehicle block
   should return to "in front of the plane = kept". Not run by me.
4. Other test changes 979f0fbd..88421d1a: `git diff --name-status -- tests` = additions only. Inside the slice history: e68fe842 deleted
   test_held_then_its_start_bunker_is_destroyed_stays_stopped_and_named and replaced it with the R16 tests (a ruling change, behaviour now
   "lost at once"). a24e7043 changed alert born-time and idle_words("severed") checks: these were reworded and strengthened (a new-event
   re-raise check was added), not loosened. c460ec4b/ea7b7adb only changed the button-text split. Nothing else was weakened that I found.

## Step 5 (UI), evidence/s1/reva2-ui.log (real Hud with the test stubs; driver RUN/tmp/reva2/reva2_ui_check.gd)
- Network page lists both bunkers: PASS ("Bunker 1 / 2 floors", "Bunker 2 / 2 floors").
- Hover on Bunker 2: "Open Bunker 2.   [Hotkey W]": PASS.
- Trip shown once: one Cancel Trip row only. PASS by reading the dump. My automatic count said 0 because it looked for "IFV" while the row names
  "MB-04 Delver" (the test's IFV constant). That is a driver fault.
- Every Network page button has a tooltip: PASS. On the floor card the G13 buttons have tooltips. These G12 buttons have none: Dig Plans,
  Surface, Attack Move, Stop, Hold (not G13, but rule 11 / "every order has a tooltip"). NOT checked against base 979f0fbd.
- SUSPECT, not traced: the floor card has a button with an EMPTY title, disabled, tip "Floor B1 · 1 vehicles parked / Unavailable: Unknown command
  type." (all four selections). It could be G12 or G13. Compare it with base, and find which builder adds it.
- Surface line grows while bored: dug cells over time [1, 3, 5, 8, 10, 13, 14]: PASS.
- Group send makes a real trip: the press calls hud._issue (network_page13.gd:663-668 -> hud.gd:1894-1896 mv.issue), the same path as a
  single send. The test applies the issued orders and gets 2 trips. NOT run in the real game.

## Not checked yet (next reviewer)
- The 6th fail-first proof (B-009, see 2; or B-017 via test_reload13, which runs a subprocess, so my in-memory revert cannot reach it).
- Root cause and tests for B-002, B-004 to B-006, B-008, B-010, B-011, B-013 to B-015, B-017 to B-022, B-027, B-029, B-030, and A-code.md findings 5 to 8.
- Step 2 item table at 88421d1a. Anchors found: replay12.gd:27, network13.gd:33/45/67/225/290, world.gd:528, understrike_floor11.gd:300/315,
  test_network13.gd:155 (no bunker cap), floor_types13.gd:21/262, content13.gd:21 (portal 400 cr / 90 ore / 100 timber), links13.gd:70/591,
  trips13.gd:281, ../PLAY_G13_S1.bat, ROADMAP.md:12-13. Gap: PERF13.md has no G13-on after-slice numbers (only the how-to, line 73), rule 8.
- Step 4 faction: Human A vs Human A capture (network13.gd:252-256 re-owns the bunker record, so the captor plays it; rule 6 "capture never
  transfers the network"). Lining stops on capture (links13 `_tick_lining` owner check, read only). The alert feed on the bunker screen in G12
  mode was not judged.
- G13-off: no new key, button or text. Not checked.
