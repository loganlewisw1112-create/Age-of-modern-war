Verdict: ACCEPT (everything outside the portal view, portal art and trips13.gd changes in progress). No blocking finding. Six minor, three cosmetic.
Stopped at the guard's budget.handoff_now (52 of 75 calls); the "Not checked" list is what is left.

Reviewer: reva3 (built none of it). Code: clean copy G13_Dev/verify/game at 88421d1a. No code edited. Drivers in RUN/tmp/reva3/.

## Findings
1. MINOR. B-009: the fix is real, but no test fails against the old code. Evidence: evidence/s1/reva3-b009.log (driver tmp/reva3/probe2.gd).
   I built the state: A = practice bunker (has a lift, so always tracked), B = a bare first-floor bunker (no lift, nothing parked, so the
   live game does not track it), trip A->B. I saved through to_dict/from_dict and applied the removed Network13.restore (copied word for word
   from 4218dac6^) to one copy. Old: the loaded hash differs from the live one at 6 of 8 checkpoints (to_portal and in_link, while B is
   untracked; `ops=[40]`, `old_eq=false`). Fixed: equal at all 8 (`fixed_eq=true`). By +60 ticks both match again (the operations tick drops
   B). The practice-pair run (evidence/s1/reva3-probe1.log, P1) shows `ops=[40, 55]` on every tick: test_save13's practice bunkers are
   always tracked, so it cannot see B-009. This matches reva2's revert passing 12/12. Needed: a test_save13 case with an untracked end bunker.
2. MINOR (cannot happen in play now). Human A captures BOTH ends of another Human A side's open link while that side's vehicle is inside it
   (reva3-probe1.log P3). The vehicle goes back and forth inside the link for good: phases over 3000 ticks were in_link 124, held 2736,
   returning 140. Its side cannot cancel the trip, because it no longer controls an entrance (network13.gd:216-218). Its population stays
   counted (`transit pop={0: 3}`). The captor can use the bored link: find_route B->A = [72], and its own Send through it previews ''.
   This breaks scope rule 6, "Capturing a hub or sector never transfers the network", and the B-005 rule (a captured bore is dropped, the
   captor pays nothing). Code: trips13.gd:668-686 (_tick_held), :702-704 (_at_end holds at a captured end), links13.gd:506-519 (usable when
   both ends share an owner). I found no G12 code path that changes an entrance's owner: grep of `.owner =` in sim/ hits only units
   (count9, patron10, infect71, vehicle_crew9, weld_shop10). So this is latent, and it belongs to slice 4 (U3-16).
   One end captured (P2): nothing is duplicated or lost. The IFV is held, turns back and parks in Bunker 1; count_check is [] on every
   tick; the bunker record is re-owned (network13.gd:252-256). The link row shows on both sides' Network pages, though neither side can use
   it (cosmetic).
3. MINOR (cannot happen in play now). A portal dig that Human A planned is finished and registered for a bunker whose side is no longer
   Human A (reva3-probe1.log P4: `portal built while owner is machine=true`). Links13.on_portal_built (links13.gd:464-471) and
   understrike_works11.gd:669-670 have no faction check. The new owner cannot use the portal (common_error refuses it), but a G13 asset was
   finished for a non-Human-A side. Fix: skip the portal record when `not Network13.plays(w, entrance.owner)`.
4. MINOR. A-code finding 7 is still open by reading: practice13.gd:94-115 `_bunker_b` places Bunker B without
   `Construction.placement_error`. Bunker A checks it (practice13.gd:64-65). Not run on another map.
5. MINOR. A-code finding 8 is unchanged: every floor type carries the G12 landing and bays (floor_types13.gd:51, PROVISIONAL), and B-001
   (the tube is never checked in `clash`; only "rises" is) is open for slice 5. FLR-01's "a floor and a shaft that would cut each other
   are refused" holds for shafts that rise, not for the tube. Both are recorded in BUGS.md and the rulings, so neither is a silent cut.
6. MINOR. SAFE-01 adds a separate `units_hash` header key (replay12.gd:27, :73-80, :107-108) instead of widening `content_hash`. That
   meets "or record why not" only if the reason is written down. I did not find it written; check docs/g13 before closing.
7. COSMETIC (G13 off). Alert lines now wrap instead of being cut with "..." (hud.gd:288, not guarded). That changes the G12 surface
   feed too, and it is outside the deliberate feed-on-bunker-screen fix. B-020 (pause_menu.gd:101-105) and B-030 (hud.gd:520-526) also
   change G12 behaviour on purpose (older G12 bugs). They are not new keys, buttons or text.
8. COSMETIC. When a group send is refused, the reason says "Bunker 2 has no free vehicle bay." although one bay is free and the
   Leviathan needs two (reva3-group-send.log).
9. COSMETIC. A-code finding 5 = B-015: fixed. Network13LinkLost carries `owners` (links13.gd:445-459), and test_links13::test_b015
   asserts [0]. I did not do a revert run of it.

## Step 1: faction rules and G13 off
- Non-Human-A: common_error (network13.gd:204-219) refuses the issuer and the owner of an entrance that is not Human A. The portal plan is
  checked in works11 (understrike_works11.gd:398-411). Registering a bunker needs Human A (network13.gd:48-50). plays() (network13.gd:67-68)
  gates every HUD builder (hud.gd:1121, 1147, 1250, 2193) and every NetworkPage13 line function (network_page13.gd:365, 422, 738, 753, 775).
  test_fct13 covers the editor, old saves, difficulty and instant build. Gaps are findings 2 and 3.
- G13 off, bunker screen: screenshots evidence/s1/reva3-g12-alerts-verify.png (88421d1a) and -base.png (979f0fbd), both with three alerts
  pushed, `g13_on=false`. Apart from the feed they look the same: same card, same buttons, same stack. The feed sits at y 104 under the
  floor title, x 12-500, in empty space. It covers no part of the floor drawing, the card or the stack with 3 lines (one of them wraps) at
  1600x900. Not tested: ALERT_MAX = 6 lines with long text, or a smaller window. Six wrapped lines would reach about y 330 and could then
  touch the floor's back-left wall.
- reva2's empty-title "Unknown command type" button: the tooltip comes from G12 code (hud.gd:1725 here = hud.gd:1704 in base). I did not
  see it on the real G12 card in my screenshots. I judge it a harness stub artefact, NOT VERIFIED.

## Step 2: slice 1 items at 88421d1a (file:line of each "Done when")
- SAFE-01: G12 save loads (test_save13:38); mid-bore and mid-trip saves have the same hash (test_save13:173, though see finding 1);
  five-seed G13-off hash in the hash5 logs (evidence/s1/*hash5.log); unit definitions hashed (replay12.gd:73-80, finding 6).
- PERF-01: tools/perf/bench13.gd, bench13.sh, fps13.gd; docs/g13/PERF13.md:32-35, 40, 69-77; G12 numbers in evidence/s1/perf01-*.
  The G13-on numbers after the slice are measured last (known).
- NET-01: world.gd:634 (setup), :690 (tick), network13.gd:22-25 (key only with cfg.network13), :33.
- NET-02: no bunker cap (grep of construction.gd and understrike11.gd finds none); sorted operations loop when on (understrike11.gd
  `ids.sort()` in _tick_operations); arrival_free/vehicle_capacity used at understrike_floor11.gd reserve sites and hud.gd:1283 (A14).
  Not found: a test that a second bunker is refused only for geology, cost, technology or territory (reva1's NOT VERIFIED stands).
- NET-03: bunker_switcher13.gd, bunker_stack.gd, under_view_switch.gd:66-91 (B opens the last bunker), hud.gd:2201-2203 (alert jump),
  network_page13.gd (page). Pictures: evidence/s1/net03-*.png.
- NET-04: world.gd:647, practice13.gd (cfg.practice13), test_practice13::test_recorded_practice_replays_identically.
- FLR-01: floor_types13.gd:13-51 (table), clash (finding 5).
- LOG-01a: content13.gd:21 (400 credits, 90 ore, 100 timber = a quarter), works11.gd:321-324, 383-389.
- LOG-01b: links13.gd:70 (validate), :216-217 (length, hp), content13.gd:11 (clearance 2, capacity 4); Atlas lining in links13 _tick_lining;
  a lined link cannot be cut (test_cut13::test_lined_link_cannot_be_cut); surface line network_surface13.gd.
- LOG-01v: trips13.gd:281 (validate), :371-380 (start); real run, step 5.
- LOG-02a: trips13.gd:648-686 (hold, turn back), _settle; count_check every tick in test_cut13 and test_net_flow13.
- FCT-S1: see step 1.
- PLAY-01: ../PLAY_G13_S1.bat:44 (`--autostart-factions=human_a,machine --autostart-stages=10,10 --autostart-options=network13,practice13`),
  practice13.gd:11 (STAGE 10), B1 workshop (practice13.gd:50).
- DOC-01: ROADMAP.md:11-13 updated; the stale "design sheets only" line is gone from g12/WOOD_DESIGNS.md (grep finds nothing).
- No stub or silent cut found beyond findings 5 and 6.

## Step 3: B-009. Finding 1.

## Step 4: other bugs (read only, no revert runs)
Each has a test that asserts the effect: B-002 test_links13:527, B-004 :437, B-005 :458, B-006 :513, B-015 :498, B-008 test_network13
(captured-by-another-faction test), B-010 test_network13 refusals, B-011 test_cut13:430, B-013/B-014/B-018/B-027 test_orders13:714-815,
B-017 test_reload13, B-020/B-021/B-022/B-029 test_fixes_s1_13:169-280, B-030 test_card_width13. I read the B-002, B-005 and B-006 tests
in full; they check the effect, not only the call. B-019 is a doc fix (not checked).

## Step 5: a real group send. PASS. Evidence: evidence/s1/reva3-group-send.log (driver tmp/reva3/group_send.gd)
Main scene, headless, PLAY_G13_S1 options, --speed=12. The link was bored by a real Connect order; the driver stepped the sim fast until
it opened (tick 1447). Bunker 1 was opened through under_switch.enter. I selected the IFV (B1) and the Leviathan (B3), and the real
"Send 2 to Bunker 2" button was pressed (pressed.emit). Result: `Sent 1 to Bunker 2: IFV #48. Not sent: Leviathan #53. Bunker 2 has no
free vehicle bay.` The IFV trip ran (`t=1748 trips=["48:in_link"]`) and arrived: `ifv_in_B=0` (Bunker 2, B1), at tick 1929 with
count_errors=[]. Only one trip arrived, so the case of two trips arriving was not seen in the real game.

## Not checked
- Revert (fail-first) runs for B-002, B-004 to B-006, B-008, B-010, B-011, B-013 to B-015, B-017 to B-022, B-027, B-029, B-030.
- Slice tests not rerun (reva2: 173/173 at 88421d1a).
- The alert feed with 6 long lines or at a smaller window; the G12 surface screen with wrapped alerts.
- A real-game group send where two trips both arrive.
- The written reason for units_hash instead of widening content_hash (finding 6).
