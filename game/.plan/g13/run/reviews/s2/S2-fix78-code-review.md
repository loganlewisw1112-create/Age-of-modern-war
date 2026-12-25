# S2 fix rounds 7-8: code review (reva25)

Scope: `git diff bc93ce1f2 b6a013131 -- sim presentation tests docs`. Commits d7a14b55a (B-216/217), f4ea85f43 (B-218/220) and b6a013131
(B-221..224). f7537bb7e (workshop art) is also in the range; I did not review it. sim/systems/trips13.gd (s2-dbg16, uncommitted) is out of scope.
The run ended early at the 70% budget NUDGE, so the mutants were prepared but never run (see the table).

## Verdict: REJECT

B-216/217, B-218, B-221, B-222, B-223 and B-224 are sound. B-220's alert suppression is too broad: it fails the brief's own condition
(finding 1). Because the plan event fires only when its text changes, a dropped alert does not come back. It is a small fix.

## Evidence I ran

- Targeted tests at HEAD b6a013131, with the uncommitted trips13.gd in the tree: `RESULT pass=187 fail=1 files=12 time_ms=382851` / `TESTS FAILED`,
  RUN/evidence/s2/reva25-tests.log. Files: test_practice13s2, test_hud13, test_floor_view13, test_text13s2, test_orders13, test_orders13s2,
  test_fullfloor13, test_storage13, test_workshop13, and the G12 HUD/hotkey tests test_hud, test_squad7 and test_cards8b. The one failure is
  test_practice13s2::test_a55_the_raid_for_every_keep_amount (keep 1 and keep 50): the carrier is still in `to_portal` at pos 0 at tick 320. This
  test passed in reva24-tests.log. None of the three commits touches the carrier path. The uncommitted trips13.gd adds a "Waiting: a parked vehicle
  blocks the way to the portal" hold, so that WIP is the likely cause. NOT VERIFIED: I did not run it against a clean trips13. I posted a `warn` to s2-dbg16.
- B-220 probe: RUN/tmp/reva25/b220_probe.gd, output in RUN/evidence/s2/reva25-b220-probe.log (see finding 1).
- Content scan: RUN/tmp/reva25/bscan.py (Human A and shared buildings, and which ones have fire keys but no weapon/t7/t71/ciws7 block).
- After the run, `git diff --stat HEAD -- presentation tests sim/systems/practice13.gd` was empty. No mutant was ever applied.

## Findings

1. **presentation/hud/network_page13.gd:388 `_reopening` and :1229: the B-220 suppression covers every link of every side.** Severity: minor
   (UX regression, and the alert is lost for good). Bug B-225.
   - What: `_reopening(net)` returns true if any link in `w.sys_state.network13.links` has `clear`. That ignores `link.owner` (links13.gd:231)
     and ignores which link the order needs. Its comment says "any of the side's links", but the code does not check the side. While it is true,
     every "No open link" plan alert is dropped (`drop: true`).
   - Why it matters: freight13.gd:373 emits Network13OrderPlan only when the plan text changes. If the alert is dropped while some other link is
     clearing, the order keeps the same text and no event fires again. The player is never told that their real link needs a Reopen. The brief requires
     the alert to fire when a different link than the one clearing is blocked; it does not. The no-crews case is handled correctly.
   - Repro (reva25-b220-probe.log, built on test_hud13's `_network_fixture`; link 700 is blocked with no crews):
     - A, no crews anywhere: `"text": "Bunker 1 · No open link from Bunker 1 to Bunker 2: reopen ..."`. Correct.
     - B, side 1 clears its own link 701: `{ "key": "plan:5", "drop": true ...}`. Wrong.
     - C, side 0 clears a different link 701: `{ "key": "plan:5", "drop": true ...}`. Wrong.
   - The same loss can happen on the right link. If crews are clearing it and it then collapses under attack (links13.gd:672 erases `clear`), or
     the clear is erased at :669/:696, the dropped line does not come back. The plan text may stay the same. NOT VERIFIED that the text stays the same.
   - Fix direction: suppress only when the link the order's route needs (freight13 `_broken_link(from, to)`) is clearing, and only for the
     player's own link. Add a test for cases B and C. test_b220_no_reopen_alert_while_crews_reopen_the_link has only one link, so it cannot catch this.

2. **sim/systems/practice13.gd:1029 `_armed_building` misses the Cruise Missile Battery.** Severity: minor (rule gap, probably low reach). Bug B-226.
   - What: a_cruise_battery (human_a, stage 9, buildable, content/g6/defs_bld_g6.json) fires through a `strike` block. Strikes._impact
     (strikes.gd:389-408) calls `Damage.apply_hit(w, shooter=battery, ...)`, so the battery becomes the scout's last_attacker. `_armed_building`
     reads only Combat.stats weapon / t7 / t71 / ciws7, so it returns false for the battery, and `_hold_fire` erases the hit. The test pin
     `HUMAN_A_ARMED` (test_practice13s2.gd:779) was taken from the same scan and leaves the battery out, so the pin fixes the gap in place.
   - It errs on the safe side, and a global-range battery may not be answerable in practice. Whether a practice13_s2 match can reach stage 9 is NOT
     VERIFIED. The decision belongs to orch: list the battery as armed, or write the exclusion into the rule and the test comment.
   - Every other listed type is right. Combat.stats weapon is what Combat itself fires. t7, t71 and ciws7 are what Turrets7, Turrets71 and Ciws7 fire.
     cn_ciws7 is `faction: "shared"`, not Human A ("buildable": false; Ciws7 mounts it on the G7 command centre roof). Its def says it fires on
     Machine ground units inside the compound, so treating it as armed is correct, and it can only be answered after it hits the party. The A57(b)
     ruling is about crews, not buildings. What covers cn_ciws7 is B-215's rule for armed buildings. cn_sentinel_barracks (`garrison_fire: false`)
     is correctly unarmed.

3. **The two edited old tests are honest.** Severity: info.
   - test_stage_loop_follows_the_sims_progress: fx79's claim holds. In fullfloor13.gd:304-308 dig starts at `ticks = total*2/3` (200 of 300).
     At :371 fit starts at `max(1, total - _dig_total)` (100). The old cases' ticks of 300 (dig) and 290 (fit) cannot come from the sim. The new
     table has 8 cases with both boundaries per phase (101/100, 51/50), so it is stricter than the old one. The new
     test_every_stage_loop_shows_for_its_share_of_its_own_phase samples real Storage and Workshop upgrades.
   - test_b147: the bound now uses `cs.y + _hover_lbl.offset_top - 2` = cs.y - BOTTOM_H - 34 (hud.gd:346), 22 px above the old bottom. It follows
     the implementation. It still catches the original B-147 (4), alerts drawn high over the north-west room art: a feed at ALERT_TOP fails both
     this bound and the unchanged `> 300` check.

4. **full_floor_view13.gd:86 stage_sub duplicates the sim's 2/3 rule.** Severity: info. `dig_len` re-derives `FullFloor13._dig_total`, including
   the total <= 2 instant case, instead of calling it. It matches today. If Q13's PROPOSED 2/3 split changes, the view will drift. Calling the sim
   function would be safer. The root cause and the fix are right: `ticks` holds only what is left of the current phase.

5. **hud.gd:2063 Shift-chord guard: no binding changed.** Severity: info. Every SHIFT+ chord is resolved by `event_key` only when it is registered,
   so registered chords still pass the guard: freight_page13 Sh+L/M/E/F/N/C/X/O, floor_card13 SHIFT+R, and the G7/G8 chords in hotkeys.gd:122-242
   and the ui7 cards. The guard returns without marking the event handled, so under_floor_view still receives Shift+A/S/H/V/B (:2560-2577) and
   match_view's bunker-mode B toggle still works. P (pause), the digit groups (hud_extras, Shift = add), Shift+Tab and ","/"." all run before the
   guard or are not letters. G12 base has no "Shift held" behaviour on bunker card buttons (no KEY_SHIFT reads in base presentation/hud or ui5/kit
   button callbacks besides idle/group, which run earlier). Shift-queueing of bunker orders is mouse-only (`_finish_select`) and is unaffected.
   test_hud, test_squad7 and test_cards8b pass in reva25-tests.log.

6. **B-218, B-221, B-222, B-223 meet their bugs.** Severity: info. `_picture_holds_room` = full13 or FFV.uses, which is true only when stage art
   with an ad_pass is drawn, so G12's overlay stays when there is no pass (test covers both). The clearing row returns the reason command
   ("Crews are already clearing this link.", links13.gd:166). `clear_percent` reads links13's own countdown. No dead paths or faction-rule breaks
   found in the reviewed files.

## Mutants

All seven were prepared in RUN/tmp/reva25 (M1..M7 .old/.new, mut.py posting as reva25, run_muts.sh). Each `.old` matches its file exactly once.
None was run, because the 70% budget NUDGE arrived first. Every result is NOT RUN, and no mutant was applied. Afterwards
`git diff --stat HEAD -- presentation tests sim/systems/practice13.gd` was empty.

| id | file | change | test | result |
|---|---|---|---|---|
| M1 | full_floor_view13.gd stage_sub | divide by `total` again | test_floor_view13 | NOT RUN |
| M2 | under_floor_view.gd `_picture_holds_room` | full13 only | test_floor_view13 | NOT RUN |
| M3 | hud.gd Shift guard | `if false and ...` | test_text13s2 | NOT RUN |
| M4 | network_page13.gd :1229 | no suppression | test_hud13 | NOT RUN |
| M5 | network_page13.gd clear_percent | ticks left instead of done | test_hud13 | NOT RUN |
| M6 | practice13.gd `_armed_building` | drop Ciws7.is_mount | test_practice13s2 (baseline already fail=1, a55) | NOT RUN |
| M7 | bunker_hud.gd place_alerts | old bottom | test_text13s2 | NOT RUN |

## NOT VERIFIED
- Every mutant result.
- That the a55 failure comes from the trips13 WIP.
- Whether stage 9 (the Cruise Battery) is reachable in practice13_s2.
- The collapse sub-case of finding 1.
- f7537bb7e.
